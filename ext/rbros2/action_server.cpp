// rclcpp_action::create_server, Server and ServerGoalHandle for action types
// loaded at runtime. rclcpp_action::Server<ActionT> needs the type at compile
// time, so the server is a ServerBase subclass doing what Server<ActionT>
// does on introspection message buffers, and the goal handle is a
// ServerGoalHandleBase subclass doing what ServerGoalHandle<ActionT> does.
#include "action.hpp"

#include <mutex>
#include <unordered_map>

#include <unique_identifier_msgs/msg/uuid.hpp>

namespace rbros2
{
namespace
{

using rclcpp_action::CancelResponse;
using rclcpp_action::GoalResponse;
using rclcpp_action::GoalUUID;
using AT = Wrap<ActionType>;
using G = Wrap<rclcpp::CallbackGroup>;

const EnumName<GoalResponse> kGoalResponses[] = {
  {"reject", GoalResponse::REJECT},
  {"accept_and_execute", GoalResponse::ACCEPT_AND_EXECUTE},
  {"accept_and_defer", GoalResponse::ACCEPT_AND_DEFER}};

const EnumName<CancelResponse> kCancelResponses[] = {
  {"reject", CancelResponse::REJECT}, {"accept", CancelResponse::ACCEPT}};

void * field(const std::shared_ptr<void> & message, size_t offset)
{
  return static_cast<char *>(message.get()) + offset;
}

GoalUUID & uuid_at(void * message, size_t offset)
{
  return reinterpret_cast<unique_identifier_msgs::msg::UUID *>(
    static_cast<char *>(message) + offset)->uuid;
}

// message_from_hash into C++-owned memory: a Ruby error is raised only after
// the caller's `owner` reference is dropped (no C++ object leaks on longjmp).
void fill_from_hash(
  std::shared_ptr<void> & owner, const MessageMembers * members, void * message, VALUE hash)
{
  struct Args
  {
    const MessageMembers * members;
    void * message;
    VALUE hash;
  } args{members, message, hash};
  int state = 0;
  rb_protect(
    [](VALUE data) -> VALUE {
      auto * a = reinterpret_cast<Args *>(data);
      message_from_hash(a->members, a->message, a->hash);
      return Qnil;
    }, reinterpret_cast<VALUE>(&args), &state);
  if (state) {
    owner.reset();
    rb_jump_tag(state);
  }
}

class ActionServer;

// ServerGoalHandle<ActionT> for a runtime action type.
class GoalHandle : public rclcpp_action::ServerGoalHandleBase
{
public:
  GoalHandle(
    std::shared_ptr<rcl_action_goal_handle_t> rcl_handle, const GoalUUID & uuid,
    std::shared_ptr<void> request, std::shared_ptr<ActionType> type,
    std::weak_ptr<ActionServer> server)
  : ServerGoalHandleBase(std::move(rcl_handle)), uuid_(uuid), request_(std::move(request)),
    type_(std::move(type)), server_(std::move(server)) {}

  ~GoalHandle() override
  {
    // As ~ServerGoalHandle: a goal dropped without a terminal state is
    // canceled. May run in the GC, so no exception may escape.
    try {
      if (try_canceling()) {
        terminal(make_response(action_msgs::msg::GoalStatus::STATUS_CANCELED));
      }
    } catch (...) {
    }
  }

  // GetResult response with the status set; the result is filled by the caller.
  std::shared_ptr<void> make_response(int8_t status) const
  {
    auto response = make_message(type_->get_result_response->members);
    *static_cast<int8_t *>(field(response, type_->get_result_status)) = status;
    return response;
  }

  void * result_of(const std::shared_ptr<void> & response) const
  {
    return field(response, type_->get_result_result);
  }

  // ServerGoalHandle::succeed / abort / canceled with a prepared response.
  void finish(int8_t status, const std::shared_ptr<void> & response)
  {
    switch (status) {
      case action_msgs::msg::GoalStatus::STATUS_SUCCEEDED: _succeed(); break;
      case action_msgs::msg::GoalStatus::STATUS_ABORTED: _abort(); break;
      default: _canceled(); break;
    }
    terminal(response);
  }

  void execute();
  void publish_feedback(const std::shared_ptr<void> & feedback_message);
  void cancel_goal() {_cancel_goal();}

  const void * goal() const {return field(request_, type_->send_goal_goal);}
  const GoalUUID & goal_id() const {return uuid_;}
  const std::shared_ptr<ActionType> & type() const {return type_;}

private:
  void terminal(const std::shared_ptr<void> & response);

  GoalUUID uuid_;
  std::shared_ptr<void> request_;
  std::shared_ptr<ActionType> type_;
  std::weak_ptr<ActionServer> server_;
};

using GH = Wrap<GoalHandle>;

// Server<ActionT> for a runtime action type; callbacks call Ruby procs.
class ActionServer : public rclcpp_action::ServerBase,
  public std::enable_shared_from_this<ActionServer>
{
public:
  ActionServer(
    const ActionNode & node, const std::string & name, std::shared_ptr<ActionType> type,
    const rcl_action_server_options_t & options, CallbackPtr handle_goal,
    CallbackPtr handle_cancel, CallbackPtr handle_accepted)
  : ServerBase(node.base, node.clock, node.logging, name, type->type_support, options),
    type_(std::move(type)), handle_goal_(std::move(handle_goal)),
    handle_cancel_(std::move(handle_cancel)), handle_accepted_(std::move(handle_accepted)) {}

  // Server<ActionT>'s on_terminal_state, on_executing and publish_feedback.
  void goal_terminal(const GoalUUID & uuid, const std::shared_ptr<void> & response)
  {
    publish_result(uuid, response);
    publish_status();
    notify_goal_terminal_state();
    std::lock_guard<std::recursive_mutex> lock(goal_handles_mutex_);
    goal_handles_.erase(uuid);
  }

  void goal_executing() {publish_status();}

  void feedback(const std::shared_ptr<void> & message) {publish_feedback(message);}

  const std::shared_ptr<ActionType> & type() const {return type_;}

protected:
  std::pair<GoalResponse, std::shared_ptr<void>>
  call_handle_goal_callback(GoalUUID & uuid, std::shared_ptr<void> request) override
  {
    const void * goal = field(request, type_->send_goal_goal);
    auto user_response = GoalResponse::REJECT;
    (*handle_goal_)(
      [&] {return rb_assoc_new(goal_id_to_rb(uuid), message_to_hash(type_->goal->members, goal));},
      [&](VALUE result) {user_response = to_enum(kGoalResponses, result, "goal response");});
    auto response = make_message(type_->send_goal_response->members);
    *static_cast<bool *>(field(response, type_->send_goal_accepted)) =
      user_response == GoalResponse::ACCEPT_AND_EXECUTE ||
      user_response == GoalResponse::ACCEPT_AND_DEFER;
    return {user_response, response};
  }

  CancelResponse call_handle_cancel_callback(const GoalUUID & uuid) override
  {
    std::shared_ptr<GoalHandle> goal_handle;
    {
      std::lock_guard<std::recursive_mutex> lock(goal_handles_mutex_);
      auto it = goal_handles_.find(uuid);
      if (it != goal_handles_.end()) {goal_handle = it->second.lock();}
    }
    auto response = CancelResponse::REJECT;
    if (!goal_handle) {return response;}
    (*handle_cancel_)(
      [&] {return GH::wrap(goal_handle);},
      [&](VALUE result) {response = to_enum(kCancelResponses, result, "cancel response");});
    if (response == CancelResponse::ACCEPT) {
      try {
        goal_handle->cancel_goal();
      } catch (const rclcpp::exceptions::RCLError & ex) {
        RCLCPP_DEBUG(
          rclcpp::get_logger("rclcpp_action"),
          "Failed to cancel goal in call_handle_cancel_callback: %s", ex.what());
        return CancelResponse::REJECT;
      }
    }
    return response;
  }

  GoalUUID get_goal_id_from_goal_request(void * message) override
  {
    return uuid_at(message, type_->send_goal_goal_id);
  }

  std::shared_ptr<void> create_goal_request() override
  {
    return make_message(type_->send_goal_request->members);
  }

  void call_goal_accepted_callback(
    std::shared_ptr<rcl_action_goal_handle_t> rcl_goal_handle, GoalUUID uuid,
    std::shared_ptr<void> goal_request_message) override
  {
    auto goal_handle = std::make_shared<GoalHandle>(
      std::move(rcl_goal_handle), uuid, std::move(goal_request_message), type_,
      weak_from_this());
    {
      std::lock_guard<std::recursive_mutex> lock(goal_handles_mutex_);
      goal_handles_[uuid] = goal_handle;
    }
    (*handle_accepted_)([&] {return GH::wrap(goal_handle);});
  }

  GoalUUID get_goal_id_from_result_request(void * message) override
  {
    return uuid_at(message, type_->get_result_goal_id);
  }

  std::shared_ptr<void> create_result_request() override
  {
    return make_message(type_->get_result_request->members);
  }

  std::shared_ptr<void> create_result_response(int8_t status) override
  {
    auto response = make_message(type_->get_result_response->members);
    *static_cast<int8_t *>(field(response, type_->get_result_status)) = status;
    return response;
  }

private:
  std::shared_ptr<ActionType> type_;
  CallbackPtr handle_goal_;
  CallbackPtr handle_cancel_;
  CallbackPtr handle_accepted_;
  std::unordered_map<GoalUUID, std::weak_ptr<GoalHandle>> goal_handles_;
  std::recursive_mutex goal_handles_mutex_;
};

void GoalHandle::terminal(const std::shared_ptr<void> & response)
{
  if (auto server = server_.lock()) {server->goal_terminal(uuid_, response);}
}

void GoalHandle::execute()
{
  _execute();
  if (auto server = server_.lock()) {server->goal_executing();}
}

void GoalHandle::publish_feedback(const std::shared_ptr<void> & feedback_message)
{
  uuid_at(feedback_message.get(), type_->feedback_goal_id) = uuid_;
  if (auto server = server_.lock()) {server->feedback(feedback_message);}
}

using S = Wrap<ActionServer>;

struct ServerTraits
{
  static constexpr const char * kEntities[] = {
    "goal_service", "result_service", "cancel_service", "expired"};
  static rclcpp::Waitable::SharedPtr waitable(VALUE self)
  {
    auto & p = S::ptr(self);
    if (!p) {rb_raise(eError, "uninitialized %s", rb_obj_classname(self));}
    return p;
  }
};

// rclcpp_action::create_server: the server is added to the node's waitables
// and removed again when the last reference goes away.
VALUE m_create_server(
  VALUE, VALUE interfaces, VALUE action_type, VALUE name, VALUE callbacks, VALUE options,
  VALUE group)
{
  auto node = to_action_node(interfaces, false);
  auto type = AT::ptr(action_type);
  auto n = to_str(name);
  Check_Type(callbacks, T_ARRAY);
  auto handle_goal = make_callback(rb_ary_entry(callbacks, 0));
  auto handle_cancel = make_callback(rb_ary_entry(callbacks, 1));
  auto handle_accepted = make_callback(rb_ary_entry(callbacks, 2));
  auto opts = NIL_P(options) ? rcl_action_server_get_default_options() :
    Wrap<rcl_action_server_options_t>::ref(options);
  auto g = to_callback_group(group);
  return S::wrap(guard([&] {
      std::weak_ptr<rclcpp::node_interfaces::NodeWaitablesInterface> weak_node = node.waitables;
      std::weak_ptr<rclcpp::CallbackGroup> weak_group = g;
      bool group_is_null = !g;
      auto deleter = [weak_node, weak_group, group_is_null](ActionServer * ptr) {
          if (auto shared_node = weak_node.lock()) {
            std::shared_ptr<ActionServer> fake(ptr, [](ActionServer *) {});
            if (group_is_null) {
              shared_node->remove_waitable(fake, nullptr);
            } else if (auto shared_group = weak_group.lock()) {
              shared_node->remove_waitable(fake, shared_group);
            }
          }
          delete ptr;
        };
      std::shared_ptr<ActionServer> server(
        new ActionServer(node, n, type, opts, handle_goal, handle_cancel, handle_accepted), deleter);
      node.waitables->add_waitable(server, g);
      return server;
    }));
}

VALUE s_action_type_name(VALUE self) {return to_rb(S::ref(self).type()->name);}

// ServerGoalHandle

VALUE gh_canceling(VALUE self)
{
  auto & h = GH::ref(self);
  return to_rb(guard([&] {return h.is_canceling();}));
}

VALUE gh_active(VALUE self)
{
  auto & h = GH::ref(self);
  return to_rb(guard([&] {return h.is_active();}));
}

VALUE gh_executing(VALUE self)
{
  auto & h = GH::ref(self);
  return to_rb(guard([&] {return h.is_executing();}));
}

VALUE gh_publish_feedback(VALUE self, VALUE feedback)
{
  auto & h = GH::ref(self);
  const auto & type = *h.type();
  auto message = make_message(type.feedback_message->members);
  fill_from_hash(message, type.feedback->members, field(message, type.feedback_feedback), feedback);
  guard([&] {h.publish_feedback(message);});
  return Qnil;
}

template<int8_t status>
VALUE gh_finish(VALUE self, VALUE result)
{
  auto & h = GH::ref(self);
  auto response = h.make_response(status);
  fill_from_hash(response, h.type()->result->members, h.result_of(response), result);
  guard([&] {h.finish(status, response);});
  return Qnil;
}

VALUE gh_execute(VALUE self)
{
  auto & h = GH::ref(self);
  guard([&] {h.execute();});
  return Qnil;
}

VALUE gh_goal(VALUE self)
{
  auto & h = GH::ref(self);
  return message_to_hash(h.type()->goal->members, h.goal());
}

VALUE gh_goal_id(VALUE self) {return goal_id_to_rb(GH::ref(self).goal_id());}

}  // namespace

rclcpp::Waitable::SharedPtr action_server_waitable(VALUE object)
{
  if (!rb_typeddata_is_kind_of(object, &S::type)) {return nullptr;}
  return ServerTraits::waitable(object);
}

void init_action_server()
{
  rb_define_module_function(mAction, "native_create_server", RUBY_METHOD_FUNC(m_create_server), 6);

  VALUE s = S::define("Server", mAction);
  rb_undef_alloc_func(s);
  WaitableMethods<ServerTraits>::define(s);
  rb_define_private_method(s, "native_action_type_name", RUBY_METHOD_FUNC(s_action_type_name), 0);

  VALUE gh = GH::define("ServerGoalHandle", mAction);
  rb_undef_alloc_func(gh);
  rb_define_method(gh, "canceling?", RUBY_METHOD_FUNC(gh_canceling), 0);
  rb_define_method(gh, "active?", RUBY_METHOD_FUNC(gh_active), 0);
  rb_define_method(gh, "executing?", RUBY_METHOD_FUNC(gh_executing), 0);
  rb_define_private_method(gh, "native_publish_feedback", RUBY_METHOD_FUNC(gh_publish_feedback), 1);
  rb_define_private_method(gh, "native_succeed",
                           RUBY_METHOD_FUNC(gh_finish<action_msgs::msg::GoalStatus::STATUS_SUCCEEDED>), 1);
  rb_define_private_method(gh, "native_abort",
                           RUBY_METHOD_FUNC(gh_finish<action_msgs::msg::GoalStatus::STATUS_ABORTED>), 1);
  rb_define_private_method(gh, "native_canceled",
                           RUBY_METHOD_FUNC(gh_finish<action_msgs::msg::GoalStatus::STATUS_CANCELED>), 1);
  rb_define_method(gh, "execute", RUBY_METHOD_FUNC(gh_execute), 0);
  rb_define_private_method(gh, "native_goal", RUBY_METHOD_FUNC(gh_goal), 0);
  rb_define_method(gh, "goal_id", RUBY_METHOD_FUNC(gh_goal_id), 0);
}

}  // namespace rbros2
