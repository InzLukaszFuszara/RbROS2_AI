// rclcpp::node_interfaces::Node*Interface bindings and Node::get_node_*_interface.
// Interface objects share ownership of their node (aliasing shared_ptr), so
// a Ruby interface keeps the node alive like the C++ shared pointers do.
// Graph and parameter methods are bound in graph.cpp / parameters.cpp on
// both RbROS2::Node and the interface class.
#include "rbros2.hpp"

namespace rbros2
{
namespace
{

namespace ni = rclcpp::node_interfaces;

using Base = Wrap<ni::NodeBaseInterface>;
using Clock = Wrap<ni::NodeClockInterface>;
using Graph = Wrap<ni::NodeGraphInterface>;
using Logging = Wrap<ni::NodeLoggingInterface>;
using Timers = Wrap<ni::NodeTimersInterface>;
using Topics = Wrap<ni::NodeTopicsInterface>;
using Services = Wrap<ni::NodeServicesInterface>;
using Parameters = Wrap<ni::NodeParametersInterface>;
using TimeSource = Wrap<ni::NodeTimeSourceInterface>;
using Waitables = Wrap<ni::NodeWaitablesInterface>;
using G = Wrap<rclcpp::CallbackGroup>;

// Interface pointer owning the whole object behind `owner`.
template<class I, class O>
std::shared_ptr<I> alias(const std::shared_ptr<O> & owner, I * iface)
{
  return std::shared_ptr<I>(owner, iface);
}

#define RBROS2_NODE_GETTER(method, W) \
  VALUE n_ ## method(VALUE self) \
  { \
    return with_node(self, [](const auto & node) { \
               return W::wrap(alias(node, node->get_ ## method().get())); \
             }); \
  }

RBROS2_NODE_GETTER(node_base_interface, Base)
RBROS2_NODE_GETTER(node_clock_interface, Clock)
RBROS2_NODE_GETTER(node_graph_interface, Graph)
RBROS2_NODE_GETTER(node_logging_interface, Logging)
RBROS2_NODE_GETTER(node_timers_interface, Timers)
RBROS2_NODE_GETTER(node_topics_interface, Topics)
RBROS2_NODE_GETTER(node_services_interface, Services)
RBROS2_NODE_GETTER(node_parameters_interface, Parameters)
RBROS2_NODE_GETTER(node_time_source_interface, TimeSource)
RBROS2_NODE_GETTER(node_waitables_interface, Waitables)

// NodeBaseInterface

VALUE b_name(VALUE self) {return rb_utf8_str_new_cstr(Base::ref(self).get_name());}
VALUE b_namespace(VALUE self) {return rb_utf8_str_new_cstr(Base::ref(self).get_namespace());}

VALUE b_fully_qualified_name(VALUE self)
{
  return rb_utf8_str_new_cstr(Base::ref(self).get_fully_qualified_name());
}

VALUE b_context(VALUE self) {return Wrap<rclcpp::Context>::wrap(Base::ref(self).get_context());}

VALUE b_create_callback_group(VALUE self, VALUE type, VALUE automatically_add)
{
  auto & b = Base::ref(self);
  auto t = to_callback_group_type(type);
  return G::wrap(guard([&] {return b.create_callback_group(t, RTEST(automatically_add));}));
}

VALUE b_default_callback_group(VALUE self)
{
  auto & b = Base::ref(self);
  return G::wrap(guard([&] {return b.get_default_callback_group();}));
}

VALUE b_callback_group_in_node(VALUE self, VALUE group)
{
  auto & b = Base::ref(self);
  auto g = G::ptr(group);
  return to_rb(guard([&] {return b.callback_group_in_node(g);}));
}

VALUE b_callback_groups(VALUE self)
{
  auto & b = Base::ref(self);
  auto groups = guard([&] {
      std::vector<rclcpp::CallbackGroup::SharedPtr> result;
      b.for_each_callback_group([&](rclcpp::CallbackGroup::SharedPtr g) {result.push_back(g);});
      return result;
    });
  VALUE result = rb_ary_new();
  for (const auto & g : groups) {rb_ary_push(result, G::wrap(g));}
  return result;
}

VALUE b_associated_with_executor_atomic(VALUE self)
{
  return to_rb(Base::ref(self).get_associated_with_executor_atomic().load());
}

VALUE b_shared_notify_guard_condition(VALUE self)
{
  auto & b = Base::ref(self);
  return Wrap<rclcpp::GuardCondition>::wrap(guard([&] {return b.get_shared_notify_guard_condition();}));
}

VALUE b_trigger_notify_guard_condition(VALUE self)
{
  auto & b = Base::ref(self);
  guard([&] {b.trigger_notify_guard_condition();});
  return Qnil;
}

VALUE b_use_intra_process_default(VALUE self)
{
  return to_rb(Base::ref(self).get_use_intra_process_default());
}

VALUE b_enable_topic_statistics_default(VALUE self)
{
  return to_rb(Base::ref(self).get_enable_topic_statistics_default());
}

VALUE b_resolve_topic_or_service_name(VALUE self, VALUE name, VALUE is_service, VALUE only_expand)
{
  auto & b = Base::ref(self);
  auto n = to_str(name);
  return to_rb(guard([&] {
      return b.resolve_topic_or_service_name(n, RTEST(is_service), RTEST(only_expand));
    }));
}

// NodeClockInterface

VALUE c_clock(VALUE self) {return Wrap<rclcpp::Clock>::wrap(Clock::ref(self).get_clock());}

// NodeGraphInterface (other methods: graph.cpp)

VALUE g_notify_graph_change(VALUE self)
{
  auto & g = Graph::ref(self);
  guard([&] {g.notify_graph_change();});
  return Qnil;
}

VALUE g_notify_shutdown(VALUE self)
{
  auto & g = Graph::ref(self);
  guard([&] {g.notify_shutdown();});
  return Qnil;
}

VALUE g_count_graph_users(VALUE self) {return SIZET2NUM(Graph::ref(self).count_graph_users());}

// NodeLoggingInterface

VALUE l_logger(VALUE self) {return Wrap<rclcpp::Logger>::wrap(Logging::ref(self).get_logger());}

VALUE l_logger_name(VALUE self)
{
  const char * name = Logging::ref(self).get_logger_name();
  return name ? rb_utf8_str_new_cstr(name) : Qnil;
}

VALUE l_create_logger_services(VALUE self, VALUE services)
{
  auto & l = Logging::ref(self);
  auto s = Services::ptr(services);
  guard([&] {l.create_logger_services(s);});
  return Qnil;
}

// NodeTimersInterface

VALUE t_add_timer(VALUE self, VALUE timer, VALUE group)
{
  auto & t = Timers::ref(self);
  auto timer_ptr = Wrap<rclcpp::TimerBase>::ptr(timer);
  auto g = to_callback_group(group);
  guard([&] {t.add_timer(timer_ptr, g);});
  return Qnil;
}

// NodeTopicsInterface

VALUE tp_add_publisher(VALUE self, VALUE publisher, VALUE group)
{
  auto & t = Topics::ref(self);
  rclcpp::PublisherBase::SharedPtr p = Wrap<rclcpp::GenericPublisher>::ptr(publisher);
  auto g = to_callback_group(group);
  guard([&] {t.add_publisher(p, g);});
  return Qnil;
}

VALUE tp_add_subscription(VALUE self, VALUE subscription, VALUE group)
{
  auto & t = Topics::ref(self);
  auto s = Wrap<rclcpp::SubscriptionBase>::ptr(subscription);
  auto g = to_callback_group(group);
  guard([&] {t.add_subscription(s, g);});
  return Qnil;
}

VALUE tp_node_base_interface(VALUE self)
{
  const auto & t = Topics::ptr(self);
  return Base::wrap(alias(t, Topics::ref(self).get_node_base_interface()));
}

VALUE tp_node_timers_interface(VALUE self)
{
  const auto & t = Topics::ptr(self);
  return Timers::wrap(alias(t, Topics::ref(self).get_node_timers_interface()));
}

VALUE tp_resolve_topic_name(VALUE self, VALUE name, VALUE only_expand)
{
  auto & t = Topics::ref(self);
  auto n = to_str(name);
  return to_rb(guard([&] {return t.resolve_topic_name(n, RTEST(only_expand));}));
}

// NodeServicesInterface

VALUE s_add_client(VALUE self, VALUE client, VALUE group)
{
  auto & s = Services::ref(self);
  auto c = to_client_base(client);
  auto g = to_callback_group(group);
  guard([&] {s.add_client(c, g);});
  return Qnil;
}

VALUE s_add_service(VALUE self, VALUE service, VALUE group)
{
  auto & s = Services::ref(self);
  auto srv = to_service_base(service);
  auto g = to_callback_group(group);
  guard([&] {s.add_service(srv, g);});
  return Qnil;
}

VALUE s_resolve_service_name(VALUE self, VALUE name, VALUE only_expand)
{
  auto & s = Services::ref(self);
  auto n = to_str(name);
  return to_rb(guard([&] {return s.resolve_service_name(n, RTEST(only_expand));}));
}

// NodeWaitablesInterface

VALUE w_add_waitable(VALUE self, VALUE waitable, VALUE group)
{
  auto & w = Waitables::ref(self);
  auto wt = to_waitable(waitable);
  auto g = to_callback_group(group);
  guard([&] {w.add_waitable(wt, g);});
  return Qnil;
}

VALUE w_remove_waitable(VALUE self, VALUE waitable, VALUE group)
{
  auto & w = Waitables::ref(self);
  auto wt = to_waitable(waitable);
  auto g = to_callback_group(group);
  w.remove_waitable(wt, g);
  return Qnil;
}

VALUE define_interface(VALUE klass)
{
  rb_undef_alloc_func(klass);
  return klass;
}

}  // namespace

ni::NodeGraphInterface & graph_interface(VALUE self)
{
  if (rb_typeddata_is_kind_of(self, &Graph::type)) {return Graph::ref(self);}
  return *with_node(self, [](const auto & n) {return n->get_node_graph_interface();});
}

ni::NodeParametersInterface & parameters_interface(VALUE self)
{
  if (rb_typeddata_is_kind_of(self, &Parameters::type)) {return Parameters::ref(self);}
  return *with_node(self, [](const auto & n) {return n->get_node_parameters_interface();});
}

void init_node_interfaces()
{
  VALUE n = mNodeMethods;
#define RBROS2_DEFINE_GETTER(method) \
  rb_define_method(n, #method, RUBY_METHOD_FUNC(n_ ## method), 0);
  RBROS2_DEFINE_GETTER(node_base_interface)
  RBROS2_DEFINE_GETTER(node_clock_interface)
  RBROS2_DEFINE_GETTER(node_graph_interface)
  RBROS2_DEFINE_GETTER(node_logging_interface)
  RBROS2_DEFINE_GETTER(node_timers_interface)
  RBROS2_DEFINE_GETTER(node_topics_interface)
  RBROS2_DEFINE_GETTER(node_services_interface)
  RBROS2_DEFINE_GETTER(node_parameters_interface)
  RBROS2_DEFINE_GETTER(node_time_source_interface)
  RBROS2_DEFINE_GETTER(node_waitables_interface)

  VALUE b = define_interface(Base::define("NodeBaseInterface"));
  rb_define_method(b, "name", RUBY_METHOD_FUNC(b_name), 0);
  rb_define_method(b, "namespace", RUBY_METHOD_FUNC(b_namespace), 0);
  rb_define_method(b, "fully_qualified_name", RUBY_METHOD_FUNC(b_fully_qualified_name), 0);
  rb_define_method(b, "context", RUBY_METHOD_FUNC(b_context), 0);
  rb_define_private_method(b, "native_create_callback_group", RUBY_METHOD_FUNC(b_create_callback_group), 2);
  rb_define_method(b, "default_callback_group", RUBY_METHOD_FUNC(b_default_callback_group), 0);
  rb_define_method(b, "callback_group_in_node?", RUBY_METHOD_FUNC(b_callback_group_in_node), 1);
  rb_define_private_method(b, "native_callback_groups", RUBY_METHOD_FUNC(b_callback_groups), 0);
  rb_define_method(b, "associated_with_executor_atomic?",
                   RUBY_METHOD_FUNC(b_associated_with_executor_atomic), 0);
  rb_define_method(b, "shared_notify_guard_condition", RUBY_METHOD_FUNC(b_shared_notify_guard_condition), 0);
  rb_define_method(b, "trigger_notify_guard_condition",
                   RUBY_METHOD_FUNC(b_trigger_notify_guard_condition), 0);
  rb_define_method(b, "use_intra_process_default?", RUBY_METHOD_FUNC(b_use_intra_process_default), 0);
  rb_define_method(b, "enable_topic_statistics_default?",
                   RUBY_METHOD_FUNC(b_enable_topic_statistics_default), 0);
  rb_define_private_method(b, "native_resolve_topic_or_service_name",
                           RUBY_METHOD_FUNC(b_resolve_topic_or_service_name), 3);

  VALUE c = define_interface(Clock::define("NodeClockInterface"));
  rb_define_method(c, "clock", RUBY_METHOD_FUNC(c_clock), 0);

  VALUE g = define_interface(Graph::define("NodeGraphInterface"));
  rb_define_method(g, "notify_graph_change", RUBY_METHOD_FUNC(g_notify_graph_change), 0);
  rb_define_method(g, "notify_shutdown", RUBY_METHOD_FUNC(g_notify_shutdown), 0);
  rb_define_method(g, "count_graph_users", RUBY_METHOD_FUNC(g_count_graph_users), 0);

  VALUE l = define_interface(Logging::define("NodeLoggingInterface"));
  rb_define_method(l, "logger", RUBY_METHOD_FUNC(l_logger), 0);
  rb_define_method(l, "logger_name", RUBY_METHOD_FUNC(l_logger_name), 0);
  rb_define_method(l, "create_logger_services", RUBY_METHOD_FUNC(l_create_logger_services), 1);

  VALUE t = define_interface(Timers::define("NodeTimersInterface"));
  rb_define_private_method(t, "native_add_timer", RUBY_METHOD_FUNC(t_add_timer), 2);

  VALUE tp = define_interface(Topics::define("NodeTopicsInterface"));
  rb_define_private_method(tp, "native_add_publisher", RUBY_METHOD_FUNC(tp_add_publisher), 2);
  rb_define_private_method(tp, "native_add_subscription", RUBY_METHOD_FUNC(tp_add_subscription), 2);
  rb_define_method(tp, "node_base_interface", RUBY_METHOD_FUNC(tp_node_base_interface), 0);
  rb_define_method(tp, "node_timers_interface", RUBY_METHOD_FUNC(tp_node_timers_interface), 0);
  rb_define_private_method(tp, "native_resolve_topic_name", RUBY_METHOD_FUNC(tp_resolve_topic_name), 2);

  VALUE s = define_interface(Services::define("NodeServicesInterface"));
  rb_define_private_method(s, "native_add_client", RUBY_METHOD_FUNC(s_add_client), 2);
  rb_define_private_method(s, "native_add_service", RUBY_METHOD_FUNC(s_add_service), 2);
  rb_define_private_method(s, "native_resolve_service_name", RUBY_METHOD_FUNC(s_resolve_service_name), 2);

  define_interface(Parameters::define("NodeParametersInterface"));
  define_interface(TimeSource::define("NodeTimeSourceInterface"));

  VALUE w = define_interface(Waitables::define("NodeWaitablesInterface"));
  rb_define_private_method(w, "native_add_waitable", RUBY_METHOD_FUNC(w_add_waitable), 2);
  rb_define_private_method(w, "native_remove_waitable", RUBY_METHOD_FUNC(w_remove_waitable), 2);
}

}  // namespace rbros2
