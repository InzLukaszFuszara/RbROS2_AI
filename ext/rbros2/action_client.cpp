// rclcpp_action::create_client / create_generic_client, the action client
// API and ClientGoalHandle. Both RbROS2::Action::Client (typed by an
// RbROS2::ActionDefinition) and RbROS2::Action::GenericClient (type name)
// are rclcpp_action::GenericClient underneath, which works on introspection
// message buffers as Client<ActionT> works on generated structs.
#include "action.hpp"

#include <atomic>

namespace rbros2
{
namespace
{

using generic_client::GenericClient;
using generic_client::GenericClientGoalHandle;
using AT = Wrap<ActionType>;
using GH = Wrap<GenericClientGoalHandle>;
using F = Wrap<FutureHandle>;
using CancelResponsePtr = GenericClient::CancelResponse::SharedPtr;

struct ClientHandle
{
  std::shared_ptr<GenericClient> client;
  std::shared_ptr<ActionType> type;
  rclcpp::Context::SharedPtr context;
};

// rclcpp_action::Client<ActionT> (create_client) and GenericClient
// (create_generic_client) as distinct Ruby classes.
struct TypedClient : ClientHandle {};
struct UntypedClient : ClientHandle {};

const EnumName<GenericClientGoalHandle::ResultCode> kResultCodes[] = {
  {"unknown", GenericClientGoalHandle::ResultCode::UNKNOWN},
  {"succeeded", GenericClientGoalHandle::ResultCode::SUCCEEDED},
  {"canceled", GenericClientGoalHandle::ResultCode::CANCELED},
  {"aborted", GenericClientGoalHandle::ResultCode::ABORTED}};

VALUE handle_to_rb(const GenericClientGoalHandle::SharedPtr & handle)
{
  return handle ? GH::wrap(handle) : Qnil;
}

// [goal_id, code, result Hash] of a WrappedResult.
VALUE wrapped_result_to_rb(
  const GenericClientGoalHandle::WrappedResult & result, const ActionType & type)
{
  VALUE code = to_sym(kResultCodes, result.code);
  VALUE values = result.result ? message_to_hash(type.result->members, result.result) : Qnil;
  return rb_ary_new_from_args(3, goal_id_to_rb(result.goal_id), code, values);
}

VALUE cancel_response_to_rb(const CancelResponsePtr & response)
{
  return response ? struct_to_hash("action_msgs/srv/CancelGoal_Response", *response) : Qnil;
}

GenericClient::CancelCallback cancel_callback(VALUE callback)
{
  if (NIL_P(callback)) {return nullptr;}
  auto cb = make_callback(callback);
  return [cb](CancelResponsePtr response) {
           (*cb)([&] {return cancel_response_to_rb(response);});
         };
}

VALUE cancel_future(std::shared_future<CancelResponsePtr> future)
{
  return F::wrap(std::make_shared<TypedFuture<CancelResponsePtr>>(
             std::move(future), cancel_response_to_rb));
}

template<class H>
struct Methods
{
  using W = Wrap<H>;

  static ClientHandle & handle(VALUE self) {return W::ref(self);}

  static rclcpp::Waitable::SharedPtr waitable(VALUE self) {return handle(self).client;}

  static constexpr const char * kEntities[] = {
    "goal_client", "result_client", "cancel_client", "feedback_subscription",
    "status_subscription"};

  static VALUE create(
    VALUE, VALUE interfaces, VALUE action_type, VALUE name, VALUE group, VALUE options)
  {
    auto node = to_action_node(interfaces, true);
    auto type = AT::ptr(action_type);
    auto n = to_str(name);
    auto g = to_callback_group(group);
    auto opts = NIL_P(options) ? rcl_action_client_get_default_options() :
      Wrap<rcl_action_client_options_t>::ref(options);
    return W::wrap(guard([&] {
        auto h = std::make_shared<H>();
        h->client = generic_client::create_generic_client(
          node.base, node.graph, node.logging, node.waitables, n, type->name, g, opts);
        h->type = type;
        h->context = node.base->get_context();
        return h;
      }));
  }

  static VALUE action_server_is_ready(VALUE self)
  {
    auto c = handle(self).client;
    return to_rb(guard([&] {return c->action_server_is_ready();}));
  }

  // ClientBase::wait_for_action_server in slices: interruptible, ends on shutdown.
  static VALUE wait_for_action_server(VALUE self, VALUE timeout)
  {
    auto & h = handle(self);
    auto c = h.client;
    auto context = h.context;
    auto limit = NIL_P(timeout) ? std::chrono::nanoseconds(-1) : to_nanoseconds(timeout);
    return to_rb(guard([&] {
        std::atomic<bool> stop{false};
        auto deadline = std::chrono::steady_clock::now() + limit;
        return without_gvl([&] {
                 constexpr auto slice = std::chrono::milliseconds(50);
                 bool forever = limit.count() < 0;
                 while (!stop) {
                   auto left = deadline - std::chrono::steady_clock::now();
                   auto step = forever ? slice : std::min<std::chrono::nanoseconds>(slice, left);
                   step = std::max(step, std::chrono::nanoseconds(0));
                   if (c->wait_for_action_server(step)) {return true;}
                   if (!context->is_valid() ||
                   (!forever && std::chrono::steady_clock::now() >= deadline))
                   {
                     return false;
                   }
                 }
                 return false;
               },
               [](void * flag) {*static_cast<std::atomic<bool> *>(flag) = true;}, &stop);
      }));
  }

  // async_send_goal(goal, options): request false sends a Goal, true a
  // SendGoal request (goal id + goal, GenericClient overload).
  static VALUE async_send_goal(VALUE self, VALUE goal, VALUE request, VALUE callbacks)
  {
    // Ruby conversions (which may raise) before any C++ object is created.
    auto & h = handle(self);
    bool is_request = RTEST(request);
    const auto * members = is_request ? h.type->send_goal_request->members : h.type->goal->members;
    void * data;
    VALUE holder = new_message_buffer(members, &data);
    message_from_hash(members, data, goal);
    Check_Type(callbacks, T_ARRAY);
    VALUE on_response = rb_ary_entry(callbacks, 0);
    VALUE on_feedback = rb_ary_entry(callbacks, 1);
    VALUE on_result = rb_ary_entry(callbacks, 2);
    auto client = h.client;
    auto type = h.type;
    GenericClient::SendGoalOptions options;
    if (!NIL_P(on_response)) {
      auto cb = make_callback(on_response);
      options.goal_response_callback = [cb](GenericClientGoalHandle::SharedPtr goal_handle) {
          (*cb)([&] {return handle_to_rb(goal_handle);});
        };
    }
    if (!NIL_P(on_feedback)) {
      auto cb = make_callback(on_feedback);
      options.feedback_callback =
        [cb, type](GenericClientGoalHandle::SharedPtr goal_handle, const void * feedback) {
          (*cb)([&] {
              return rb_assoc_new(
                handle_to_rb(goal_handle), message_to_hash(type->feedback->members, feedback));
            });
        };
    }
    if (!NIL_P(on_result)) {
      auto cb = make_callback(on_result);
      options.result_callback = [cb, type](const GenericClientGoalHandle::WrappedResult & result) {
          (*cb)([&] {return wrapped_result_to_rb(result, *type);});
        };
    }
    auto future = guard([&] {
        return is_request ? client->async_send_goal(data, options) :
        client->async_send_goal(data, members->size_of_, options);
      });
    RB_GC_GUARD(holder);
    return F::wrap(std::make_shared<TypedFuture<GenericClientGoalHandle::SharedPtr>>(
               std::move(future), handle_to_rb));
  }

  static VALUE async_get_result(VALUE self, VALUE goal_handle, VALUE callback)
  {
    auto gh = GH::ptr(goal_handle);
    auto & h = handle(self);
    auto client = h.client;
    auto type = h.type;
    GenericClient::ResultCallback result_callback;
    if (!NIL_P(callback)) {
      auto cb = make_callback(callback);
      result_callback = [cb, type](const GenericClientGoalHandle::WrappedResult & result) {
          (*cb)([&] {return wrapped_result_to_rb(result, *type);});
        };
    }
    auto future = guard([&] {return client->async_get_result(gh, result_callback);});
    return F::wrap(std::make_shared<TypedFuture<GenericClientGoalHandle::WrappedResult>>(
               std::move(future), [type](const GenericClientGoalHandle::WrappedResult & result) {
                 return wrapped_result_to_rb(result, *type);
               }));
  }

  static VALUE async_cancel_goal(VALUE self, VALUE goal_handle, VALUE callback)
  {
    auto gh = GH::ptr(goal_handle);
    auto client = handle(self).client;
    auto cb = cancel_callback(callback);
    return cancel_future(guard([&] {return client->async_cancel_goal(gh, cb);}));
  }

  static VALUE async_cancel_all_goals(VALUE self, VALUE callback)
  {
    auto client = handle(self).client;
    auto cb = cancel_callback(callback);
    return cancel_future(guard([&] {return client->async_cancel_all_goals(cb);}));
  }

  static VALUE async_cancel_goals_before(VALUE self, VALUE stamp, VALUE callback)
  {
    const auto & time = Wrap<rclcpp::Time>::ref(stamp);
    auto client = handle(self).client;
    auto cb = cancel_callback(callback);
    return cancel_future(guard([&] {return client->async_cancel_goals_before(time, cb);}));
  }

  static VALUE stop_callbacks(VALUE self, VALUE goal)
  {
    bool by_handle = rb_typeddata_is_kind_of(goal, &GH::type);
    rclcpp_action::GoalUUID id{};
    if (!by_handle) {id = goal_id_from_rb(goal);}
    auto gh = by_handle ? GH::ptr(goal) : GenericClientGoalHandle::SharedPtr();
    auto client = handle(self).client;
    guard([&] {by_handle ? client->stop_callbacks(gh) : client->stop_callbacks(id);});
    return Qnil;
  }

  static VALUE action_type_name(VALUE self) {return to_rb(handle(self).type->name);}

  static void define(const char * name, const char * factory)
  {
    VALUE k = W::define(name, mAction);
    rb_undef_alloc_func(k);
    rb_define_module_function(mAction, factory, RUBY_METHOD_FUNC(create), 5);
    rb_define_method(k, "action_server_is_ready?", RUBY_METHOD_FUNC(action_server_is_ready), 0);
    rb_define_private_method(k, "native_wait_for_action_server",
                             RUBY_METHOD_FUNC(wait_for_action_server), 1);
    rb_define_private_method(k, "native_async_send_goal", RUBY_METHOD_FUNC(async_send_goal), 3);
    rb_define_private_method(k, "native_async_get_result", RUBY_METHOD_FUNC(async_get_result), 2);
    rb_define_private_method(k, "native_async_cancel_goal", RUBY_METHOD_FUNC(async_cancel_goal), 2);
    rb_define_private_method(k, "native_async_cancel_all_goals",
                             RUBY_METHOD_FUNC(async_cancel_all_goals), 1);
    rb_define_private_method(k, "native_async_cancel_goals_before",
                             RUBY_METHOD_FUNC(async_cancel_goals_before), 2);
    rb_define_method(k, "stop_callbacks", RUBY_METHOD_FUNC(stop_callbacks), 1);
    rb_define_private_method(k, "native_action_type_name", RUBY_METHOD_FUNC(action_type_name), 0);
    WaitableMethods<Methods>::define(k);
  }
};

// ClientGoalHandle

VALUE gh_goal_id(VALUE self) {return goal_id_to_rb(GH::ref(self).get_goal_id());}

VALUE gh_goal_stamp(VALUE self)
{
  return Wrap<rclcpp::Time>::wrap(GH::ref(self).get_goal_stamp());
}

VALUE gh_status(VALUE self) {return INT2FIX(GH::ref(self).get_status());}
VALUE gh_feedback_aware(VALUE self) {return to_rb(GH::ref(self).is_feedback_aware());}
VALUE gh_result_aware(VALUE self) {return to_rb(GH::ref(self).is_result_aware());}

}  // namespace

rclcpp::Waitable::SharedPtr action_client_waitable(VALUE object)
{
  if (rb_typeddata_is_kind_of(object, &Wrap<TypedClient>::type)) {
    return Methods<TypedClient>::waitable(object);
  }
  if (rb_typeddata_is_kind_of(object, &Wrap<UntypedClient>::type)) {
    return Methods<UntypedClient>::waitable(object);
  }
  return nullptr;
}

void init_action_client()
{
  Methods<TypedClient>::define("Client", "native_create_client");
  Methods<UntypedClient>::define("GenericClient", "native_create_generic_client");

  VALUE gh = GH::define("ClientGoalHandle", mAction);
  rb_undef_alloc_func(gh);
  rb_define_method(gh, "goal_id", RUBY_METHOD_FUNC(gh_goal_id), 0);
  rb_define_method(gh, "goal_stamp", RUBY_METHOD_FUNC(gh_goal_stamp), 0);
  rb_define_method(gh, "status", RUBY_METHOD_FUNC(gh_status), 0);
  rb_define_method(gh, "feedback_aware?", RUBY_METHOD_FUNC(gh_feedback_aware), 0);
  rb_define_method(gh, "result_aware?", RUBY_METHOD_FUNC(gh_result_aware), 0);
}

}  // namespace rbros2
