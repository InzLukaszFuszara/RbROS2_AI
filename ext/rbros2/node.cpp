// rclcpp::NodeOptions and rclcpp::Node bindings.
#include "rbros2.hpp"

namespace rbros2
{

VALUE mNodeMethods = Qnil;

namespace
{

using NO = Wrap<rclcpp::NodeOptions>;
using N = Wrap<rclcpp::Node>;

// NodeOptions

VALUE no_initialize(VALUE self)
{
  NO::ptr(self) = guard([] {return std::make_shared<rclcpp::NodeOptions>();});
  return self;
}

VALUE no_context(VALUE self) {return Wrap<rclcpp::Context>::wrap(NO::ref(self).context());}

VALUE no_set_context(VALUE self, VALUE context)
{
  NO::ref(self).context(Wrap<rclcpp::Context>::ptr(context));
  return context;
}

VALUE no_arguments(VALUE self) {return to_rb(NO::ref(self).arguments());}

VALUE no_set_arguments(VALUE self, VALUE arguments)
{
  auto & o = NO::ref(self);
  auto args = to_strings(arguments);
  guard([&] {o.arguments(args);});
  return arguments;
}

VALUE no_clock_type(VALUE self) {return to_rb(NO::ref(self).clock_type());}

VALUE no_set_clock_type(VALUE self, VALUE type)
{
  NO::ref(self).clock_type(to_clock_type(type));
  return type;
}

#define RBROS2_BOOL_OPTION(opt) \
  VALUE no_ ## opt(VALUE self) {return to_rb(NO::ref(self).opt());} \
  VALUE no_set_ ## opt(VALUE self, VALUE value) \
  { \
    NO::ref(self).opt(RTEST(value)); \
    return value; \
  }

#define RBROS2_BOOL_OPTIONS(X) \
  X(use_global_arguments) X(enable_rosout) X(use_intra_process_comms) \
  X(enable_topic_statistics) X(start_parameter_services) \
  X(start_parameter_event_publisher) X(use_clock_thread) X(enable_logger_service) \
  X(allow_undeclared_parameters) X(automatically_declare_parameters_from_overrides)

RBROS2_BOOL_OPTIONS(RBROS2_BOOL_OPTION)

#define RBROS2_QOS_OPTION(opt) \
  VALUE no_ ## opt(VALUE self) {return Wrap<rclcpp::QoS>::wrap(NO::ref(self).opt());} \
  VALUE no_set_ ## opt(VALUE self, VALUE qos) \
  { \
    NO::ref(self).opt(Wrap<rclcpp::QoS>::ref(qos)); \
    return qos; \
  }

RBROS2_QOS_OPTION(clock_qos)
RBROS2_QOS_OPTION(parameter_event_qos)
RBROS2_QOS_OPTION(rosout_qos)

// Node

VALUE n_initialize(VALUE self, VALUE name, VALUE ns, VALUE options)
{
  auto n = to_str(name);
  auto s = to_str(ns);
  auto o = NIL_P(options) ? rclcpp::NodeOptions() : NO::ref(options);
  N::ptr(self) = guard([&] {return std::make_shared<rclcpp::Node>(n, s, o);});
  return self;
}

// Shared with LifecycleNode (RbROS2::NodeMethods).

VALUE n_name(VALUE self)
{
  return with_node(self, [](const auto & n) {return rb_utf8_str_new_cstr(n->get_name());});
}

VALUE n_namespace(VALUE self)
{
  return with_node(self, [](const auto & n) {return rb_utf8_str_new_cstr(n->get_namespace());});
}

VALUE n_fully_qualified_name(VALUE self)
{
  return with_node(self, [](const auto & n) {
             return rb_utf8_str_new_cstr(n->get_fully_qualified_name());
           });
}

VALUE n_logger(VALUE self)
{
  return with_node(self, [](const auto & n) {return Wrap<rclcpp::Logger>::wrap(n->get_logger());});
}

VALUE n_clock(VALUE self)
{
  return with_node(self, [](const auto & n) {return Wrap<rclcpp::Clock>::wrap(n->get_clock());});
}

VALUE n_now(VALUE self)
{
  return with_node(self, [](const auto & n) {
             return Wrap<rclcpp::Time>::wrap(guard([&] {return n->now();}));
           });
}

VALUE n_node_options(VALUE self)
{
  return with_node(self, [](const auto & n) {return NO::wrap(n->get_node_options());});
}

// Node only.

VALUE n_sub_namespace(VALUE self) {return to_rb(N::ref(self).get_sub_namespace());}
VALUE n_effective_namespace(VALUE self) {return to_rb(N::ref(self).get_effective_namespace());}

VALUE n_create_sub_node(VALUE self, VALUE sub_namespace)
{
  auto & n = N::ref(self);
  auto s = to_str(sub_namespace);
  return N::wrap(guard([&] {return n.create_sub_node(s);}));
}

}  // namespace

void init_node()
{
  VALUE no = NO::define("NodeOptions");
  rb_define_method(no, "initialize", RUBY_METHOD_FUNC(no_initialize), 0);
  rb_define_method(no, "context", RUBY_METHOD_FUNC(no_context), 0);
  rb_define_method(no, "context=", RUBY_METHOD_FUNC(no_set_context), 1);
  rb_define_method(no, "arguments", RUBY_METHOD_FUNC(no_arguments), 0);
  rb_define_method(no, "arguments=", RUBY_METHOD_FUNC(no_set_arguments), 1);
  rb_define_method(no, "clock_type", RUBY_METHOD_FUNC(no_clock_type), 0);
  rb_define_method(no, "clock_type=", RUBY_METHOD_FUNC(no_set_clock_type), 1);
#define RBROS2_DEFINE_BOOL(opt) \
  rb_define_method(no, #opt "?", RUBY_METHOD_FUNC(no_ ## opt), 0); \
  rb_define_method(no, #opt "=", RUBY_METHOD_FUNC(no_set_ ## opt), 1);
  RBROS2_BOOL_OPTIONS(RBROS2_DEFINE_BOOL)
#define RBROS2_DEFINE_QOS(opt) \
  rb_define_method(no, #opt, RUBY_METHOD_FUNC(no_ ## opt), 0); \
  rb_define_method(no, #opt "=", RUBY_METHOD_FUNC(no_set_ ## opt), 1);
  RBROS2_DEFINE_QOS(clock_qos)
  RBROS2_DEFINE_QOS(parameter_event_qos)
  RBROS2_DEFINE_QOS(rosout_qos)

  mNodeMethods = rb_define_module_under(mRbROS2, "NodeMethods");
  VALUE m = mNodeMethods;
  rb_define_method(m, "name", RUBY_METHOD_FUNC(n_name), 0);
  rb_define_method(m, "namespace", RUBY_METHOD_FUNC(n_namespace), 0);
  rb_define_method(m, "fully_qualified_name", RUBY_METHOD_FUNC(n_fully_qualified_name), 0);
  rb_define_method(m, "logger", RUBY_METHOD_FUNC(n_logger), 0);
  rb_define_method(m, "clock", RUBY_METHOD_FUNC(n_clock), 0);
  rb_define_method(m, "now", RUBY_METHOD_FUNC(n_now), 0);
  rb_define_method(m, "node_options", RUBY_METHOD_FUNC(n_node_options), 0);

  VALUE n = N::define("Node");
  rb_include_module(n, m);
  rb_define_private_method(n, "native_initialize", RUBY_METHOD_FUNC(n_initialize), 3);
  rb_define_method(n, "sub_namespace", RUBY_METHOD_FUNC(n_sub_namespace), 0);
  rb_define_method(n, "effective_namespace", RUBY_METHOD_FUNC(n_effective_namespace), 0);
  rb_define_method(n, "create_sub_node", RUBY_METHOD_FUNC(n_create_sub_node), 1);
}

}  // namespace rbros2
