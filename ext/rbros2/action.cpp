// rclcpp_action common parts: action types loaded at runtime (action type
// support handle from the rosidl_typesupport_cpp library), server and client
// options (rcl_action_*_options_t), GoalUUID helpers (rclcpp_action::to_string),
// DefaultActionStatusQoS and the Waitable API of action servers and clients.
#include "action.hpp"

#include <cstring>

#include <rclcpp/typesupport_helpers.hpp>

namespace rbros2
{

VALUE mAction = Qnil;

namespace
{

using AT = Wrap<ActionType>;
using MT = Wrap<MessageType>;
using Q = Wrap<rclcpp::QoS>;
using D = Wrap<rclcpp::Duration>;
using SO = Wrap<rcl_action_server_options_t>;
using CO = Wrap<rcl_action_client_options_t>;

// rosidl_typesupport_cpp::get_action_type_support_handle<ActionT>() for a
// runtime type name (symbol of the type support library).
const rosidl_action_type_support_t * action_type_support(
  const std::string & type, rcpputils::SharedLibrary & library)
{
  std::string package;
  std::string middle;
  std::string name;
  std::tie(package, middle, name) = rclcpp::extract_type_identifier(type);
  if (middle.empty()) {middle = "action";}
  auto symbol = "rosidl_typesupport_cpp__get_action_type_support_handle__" + package + "__" +
    middle + "__" + name;
  if (!library.has_symbol(symbol)) {
    throw std::runtime_error("action type support not found for " + type + " (" + symbol + ")");
  }
  using Get = const rosidl_action_type_support_t * (*)();
  return reinterpret_cast<Get>(library.get_symbol(symbol))();
}

// ActionType

VALUE at_initialize(VALUE self, VALUE name, VALUE messages)
{
  auto type = to_str(name);
  Check_Type(messages, T_ARRAY);
  if (RARRAY_LEN(messages) != 8) {rb_raise(rb_eArgError, "8 message types expected");}
  std::shared_ptr<MessageType> m[8];
  for (long i = 0; i < 8; ++i) {m[i] = MT::ptr(rb_ary_entry(messages, i));}
  auto t = std::make_shared<ActionType>();
  t->send_goal_goal_id = member_offset(m[3]->members, "goal_id");
  t->send_goal_goal = member_offset(m[3]->members, "goal");
  t->send_goal_accepted = member_offset(m[4]->members, "accepted");
  t->get_result_goal_id = member_offset(m[5]->members, "goal_id");
  t->get_result_status = member_offset(m[6]->members, "status");
  t->get_result_result = member_offset(m[6]->members, "result");
  t->feedback_goal_id = member_offset(m[7]->members, "goal_id");
  t->feedback_feedback = member_offset(m[7]->members, "feedback");
  AT::ptr(self) = guard([&] {
      t->name = type;
      t->library = typesupport_library(type, "rosidl_typesupport_cpp");
      t->type_support = action_type_support(type, *t->library);
      t->goal = m[0];
      t->result = m[1];
      t->feedback = m[2];
      t->send_goal_request = m[3];
      t->send_goal_response = m[4];
      t->get_result_request = m[5];
      t->get_result_response = m[6];
      t->feedback_message = m[7];
      return t;
    });
  return self;
}

VALUE at_name(VALUE self) {return to_rb(AT::ref(self).name);}

// Options (rcl_action_server_options_t / rcl_action_client_options_t)

VALUE so_initialize(VALUE self)
{
  SO::ptr(self) = std::make_shared<rcl_action_server_options_t>(
    rcl_action_server_get_default_options());
  return self;
}

VALUE co_initialize(VALUE self)
{
  CO::ptr(self) = std::make_shared<rcl_action_client_options_t>(
    rcl_action_client_get_default_options());
  return self;
}

VALUE qos_to_rb(const rmw_qos_profile_t & profile)
{
  return Q::wrap(rclcpp::QoS(rclcpp::QoSInitialization::from_rmw(profile), profile));
}

template<class S, rmw_qos_profile_t S::* field>
VALUE qos_get(VALUE self) {return qos_to_rb(Wrap<S>::ref(self).*field);}

template<class S, rmw_qos_profile_t S::* field>
VALUE qos_set(VALUE self, VALUE qos)
{
  Wrap<S>::ref(self).*field = Q::ref(qos).get_rmw_qos_profile();
  return qos;
}

VALUE so_result_timeout(VALUE self)
{
  return D::wrap(rclcpp::Duration::from_nanoseconds(SO::ref(self).result_timeout.nanoseconds));
}

VALUE so_set_result_timeout(VALUE self, VALUE duration)
{
  SO::ref(self).result_timeout.nanoseconds = D::ref(duration).nanoseconds();
  return duration;
}

#define RBROS2_QOS_FIELDS(X) \
  X(goal_service_qos) X(cancel_service_qos) X(result_service_qos) \
  X(feedback_topic_qos) X(status_topic_qos)

// Module functions

VALUE m_to_string(VALUE, VALUE goal_id)
{
  auto id = goal_id_from_rb(goal_id);
  return to_rb(rclcpp_action::to_string(id));
}

VALUE dq_initialize(VALUE self)
{
  Q::ptr(self) = guard([] {
      return std::static_pointer_cast<rclcpp::QoS>(
        std::make_shared<rclcpp_action::DefaultActionStatusQoS>());
    });
  return self;
}

// Opaque data of Waitable::take_data, passed back to Waitable::execute.
struct WaitableData
{
  std::shared_ptr<void> data;
};

using WD = Wrap<WaitableData>;

}  // namespace

VALUE goal_id_to_rb(const rclcpp_action::GoalUUID & goal_id)
{
  VALUE out = rb_ary_new_capa(static_cast<long>(goal_id.size()));
  for (auto byte : goal_id) {rb_ary_push(out, INT2FIX(byte));}
  return out;
}

rclcpp_action::GoalUUID goal_id_from_rb(VALUE goal_id)
{
  VALUE bytes = rb_Array(goal_id);
  rclcpp_action::GoalUUID id{};
  if (RARRAY_LEN(bytes) != static_cast<long>(id.size())) {
    rb_raise(rb_eArgError, "goal id must have %zu bytes", id.size());
  }
  for (size_t i = 0; i < id.size(); ++i) {
    id[i] = static_cast<uint8_t>(NUM2UINT(rb_ary_entry(bytes, static_cast<long>(i))));
  }
  return id;
}

size_t member_offset(const MessageMembers * members, const char * name)
{
  for (uint32_t i = 0; i < members->member_count_; ++i) {
    if (std::strcmp(members->members_[i].name_, name) == 0) {return members->members_[i].offset_;}
  }
  rb_raise(eError, "%s has no member %s", members->message_name_, name);
}

ActionNode to_action_node(VALUE interfaces, bool graph)
{
  namespace ni = rclcpp::node_interfaces;
  Check_Type(interfaces, T_ARRAY);
  ActionNode n;
  n.base = Wrap<ni::NodeBaseInterface>::ptr(rb_ary_entry(interfaces, 0));
  if (graph) {
    n.graph = Wrap<ni::NodeGraphInterface>::ptr(rb_ary_entry(interfaces, 1));
  } else {
    n.clock = Wrap<ni::NodeClockInterface>::ptr(rb_ary_entry(interfaces, 1));
  }
  n.logging = Wrap<ni::NodeLoggingInterface>::ptr(rb_ary_entry(interfaces, 2));
  n.waitables = Wrap<ni::NodeWaitablesInterface>::ptr(rb_ary_entry(interfaces, 3));
  if (!n.base || (graph ? !n.graph : !n.clock) || !n.logging || !n.waitables) {
    rb_raise(eError, "uninitialized node interface");
  }
  return n;
}

VALUE wrap_waitable_data(std::shared_ptr<void> data)
{
  return WD::wrap(std::make_shared<WaitableData>(WaitableData{std::move(data)}));
}

std::shared_ptr<void> waitable_data(VALUE data)
{
  return NIL_P(data) ? nullptr : WD::ref(data).data;
}

void init_action()
{
  mAction = rb_define_module_under(mRbROS2, "Action");

  VALUE at = AT::define("ActionType");
  rb_define_method(at, "initialize", RUBY_METHOD_FUNC(at_initialize), 2);
  rb_define_method(at, "name", RUBY_METHOD_FUNC(at_name), 0);

  VALUE so = SO::define("ServerOptions", mAction);
  rb_define_method(so, "initialize", RUBY_METHOD_FUNC(so_initialize), 0);
  VALUE co = CO::define("ClientOptions", mAction);
  rb_define_method(co, "initialize", RUBY_METHOD_FUNC(co_initialize), 0);
#define RBROS2_DEFINE_QOS(field) \
  rb_define_method(so, #field, RUBY_METHOD_FUNC((qos_get<rcl_action_server_options_t, &rcl_action_server_options_t::field>)), 0); \
  rb_define_method(so, #field "=", \
    RUBY_METHOD_FUNC((qos_set<rcl_action_server_options_t, &rcl_action_server_options_t::field>)), 1); \
  rb_define_method(co, #field, RUBY_METHOD_FUNC((qos_get<rcl_action_client_options_t, &rcl_action_client_options_t::field>)), 0); \
  rb_define_method(co, #field "=", \
    RUBY_METHOD_FUNC((qos_set<rcl_action_client_options_t, &rcl_action_client_options_t::field>)), 1);
  RBROS2_QOS_FIELDS(RBROS2_DEFINE_QOS)
  rb_define_method(so, "result_timeout", RUBY_METHOD_FUNC(so_result_timeout), 0);
  rb_define_method(so, "result_timeout=", RUBY_METHOD_FUNC(so_set_result_timeout), 1);

  rb_define_module_function(mAction, "to_string", RUBY_METHOD_FUNC(m_to_string), 1);

  VALUE dq = rb_define_class_under(mAction, "DefaultActionStatusQoS", Q::klass);
  rb_define_method(dq, "initialize", RUBY_METHOD_FUNC(dq_initialize), 0);

  VALUE wd = WD::define("WaitableData", mAction);
  rb_undef_alloc_func(wd);

  init_action_server();
  init_action_client();
}

}  // namespace rbros2
