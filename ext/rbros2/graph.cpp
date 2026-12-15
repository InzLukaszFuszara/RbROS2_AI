// ROS graph queries of rclcpp::Node (NodeGraphInterface), TopicEndpointInfo
// and graph events (rclcpp::Event).
#include "rbros2.hpp"

#include <atomic>
#include <map>
#include <tuple>

#include <rosidl_runtime_c/type_hash.h>

namespace rbros2
{
namespace
{

using N = Wrap<rclcpp::Node>;
using I = Wrap<rclcpp::TopicEndpointInfo>;
using Ev = Wrap<rclcpp::Event>;

const EnumName<rclcpp::EndpointType> kEndpointTypes[] = {
  {"invalid", rclcpp::EndpointType::Invalid},
  {"publisher", rclcpp::EndpointType::Publisher},
  {"subscription", rclcpp::EndpointType::Subscription}};

VALUE names_and_types_to_rb(const std::map<std::string, std::vector<std::string>> & names_and_types)
{
  VALUE hash = rb_hash_new();
  for (const auto & [name, types] : names_and_types) {
    rb_hash_aset(hash, to_rb(name), to_rb(types));
  }
  return hash;
}

// Graph interface of a Node or NodeGraphInterface receiver.
rclcpp::node_interfaces::NodeGraphInterface * graph(VALUE self) {return &graph_interface(self);}

VALUE n_node_names(VALUE self)
{
  auto g = graph(self);
  return to_rb(guard([&] {return g->get_node_names();}));
}

VALUE n_topic_names_and_types(VALUE self, VALUE no_demangle)
{
  auto g = graph(self);
  return names_and_types_to_rb(guard([&] {return g->get_topic_names_and_types(RTEST(no_demangle));}));
}

VALUE n_service_names_and_types(VALUE self)
{
  auto g = graph(self);
  return names_and_types_to_rb(guard([&] {return g->get_service_names_and_types();}));
}

#define BY_NODE(method) \
  VALUE n_ ## method(VALUE self, VALUE node_name, VALUE node_namespace) \
  { \
    auto g = graph(self); \
    auto name = to_str(node_name); \
    auto ns = to_str(node_namespace); \
    return names_and_types_to_rb(guard([&] {return g->method(name, ns);})); \
  }

BY_NODE(get_service_names_and_types_by_node)
BY_NODE(get_client_names_and_types_by_node)
BY_NODE(get_publisher_names_and_types_by_node)
BY_NODE(get_subscriber_names_and_types_by_node)

VALUE n_node_names_and_namespaces(VALUE self)
{
  auto g = graph(self);
  auto pairs = guard([&] {return g->get_node_names_and_namespaces();});
  VALUE result = rb_ary_new();
  for (const auto & [name, ns] : pairs) {
    rb_ary_push(result, rb_assoc_new(to_rb(name), to_rb(ns)));
  }
  return result;
}

VALUE n_node_names_with_enclaves(VALUE self)
{
  auto g = graph(self);
  auto tuples = guard([&] {return g->get_node_names_with_enclaves();});
  VALUE result = rb_ary_new();
  for (const auto & [name, ns, enclave] : tuples) {
    rb_ary_push(result, rb_ary_new_from_args(3, to_rb(name), to_rb(ns), to_rb(enclave)));
  }
  return result;
}

#define COUNT(method) \
  VALUE n_ ## method(VALUE self, VALUE name) \
  { \
    auto g = graph(self); \
    auto n = to_str(name); \
    return SIZET2NUM(guard([&] {return g->method(n);})); \
  }

COUNT(count_publishers)
COUNT(count_subscribers)
COUNT(count_clients)
COUNT(count_services)

template<bool Publishers>
VALUE n_info_by_topic(VALUE self, VALUE topic, VALUE no_mangle)
{
  auto g = graph(self);
  auto t = to_str(topic);
  auto infos = guard([&] {
      return Publishers ? g->get_publishers_info_by_topic(t, RTEST(no_mangle)) :
      g->get_subscriptions_info_by_topic(t, RTEST(no_mangle));
    });
  VALUE result = rb_ary_new();
  for (const auto & info : infos) {rb_ary_push(result, I::wrap(info));}
  return result;
}

VALUE n_graph_event(VALUE self)
{
  auto g = graph(self);
  return Ev::wrap(guard([&] {return g->get_graph_event();}));
}

VALUE n_wait_for_graph_change(VALUE self, VALUE event, VALUE timeout)
{
  auto g = graph(self);
  // A NodeGraphInterface has no context; it then waits for the event or timeout only.
  auto ctx = RTEST(rb_obj_is_kind_of(self, mNodeMethods)) ?
    node_base_interface(self)->get_context() : nullptr;
  auto e = Ev::ptr(event);
  auto limit = to_nanoseconds(timeout);
  guard([&] {
      std::atomic<bool> stop{false};
      auto deadline = std::chrono::steady_clock::now() + limit;
      without_gvl([&] {
          constexpr auto slice = std::chrono::milliseconds(50);
          for (;;) {
            auto left = deadline - std::chrono::steady_clock::now();
            g->wait_for_graph_change(e, std::max(std::min<std::chrono::nanoseconds>(slice, left),
            std::chrono::nanoseconds(0)));
            if (stop || e->check() || (ctx && !ctx->is_valid()) || std::chrono::steady_clock::now() >= deadline) {
              return true;
            }
          }
        },
        [](void * flag) {*static_cast<std::atomic<bool> *>(flag) = true;}, &stop);
    });
  return Qnil;
}

// TopicEndpointInfo

VALUE i_node_name(VALUE self) {return to_rb(I::ref(self).node_name());}
VALUE i_node_namespace(VALUE self) {return to_rb(I::ref(self).node_namespace());}
VALUE i_topic_type(VALUE self) {return to_rb(I::ref(self).topic_type());}
VALUE i_endpoint_type(VALUE self) {return to_sym(kEndpointTypes, I::ref(self).endpoint_type());}

VALUE i_endpoint_gid(VALUE self)
{
  VALUE result = rb_ary_new();
  for (auto byte : I::ref(self).endpoint_gid()) {rb_ary_push(result, INT2FIX(byte));}
  return result;
}

VALUE i_qos_profile(VALUE self) {return Wrap<rclcpp::QoS>::wrap(I::ref(self).qos_profile());}

VALUE i_topic_type_hash(VALUE self)
{
  const auto & hash = I::ref(self).topic_type_hash();
  char * text = nullptr;
  auto allocator = rcutils_get_default_allocator();
  if (rosidl_stringify_type_hash(&hash, allocator, &text) != RCUTILS_RET_OK) {
    rb_raise(eError, "cannot stringify type hash");
  }
  VALUE result = rb_utf8_str_new_cstr(text);
  allocator.deallocate(text, allocator.state);
  return result;
}

// Event

VALUE ev_initialize(VALUE self)
{
  Ev::ptr(self) = std::make_shared<rclcpp::Event>();
  return self;
}

VALUE ev_set(VALUE self) {return to_rb(Ev::ref(self).set());}
VALUE ev_check(VALUE self) {return to_rb(Ev::ref(self).check());}
VALUE ev_check_and_clear(VALUE self) {return to_rb(Ev::ref(self).check_and_clear());}

}  // namespace

void init_graph()
{
  // Graph methods of both rclcpp::Node and rclcpp_lifecycle::LifecycleNode.
  for (VALUE n : {mNodeMethods, Wrap<rclcpp::node_interfaces::NodeGraphInterface>::klass}) {
    rb_define_method(n, "node_names", RUBY_METHOD_FUNC(n_node_names), 0);
    rb_define_private_method(n, "native_topic_names_and_types", RUBY_METHOD_FUNC(n_topic_names_and_types), 1);
    rb_define_method(n, "service_names_and_types", RUBY_METHOD_FUNC(n_service_names_and_types), 0);
    rb_define_method(n, "get_service_names_and_types_by_node",
                     RUBY_METHOD_FUNC(n_get_service_names_and_types_by_node), 2);
    rb_define_method(n, "count_publishers", RUBY_METHOD_FUNC(n_count_publishers), 1);
    rb_define_method(n, "count_subscribers", RUBY_METHOD_FUNC(n_count_subscribers), 1);
    rb_define_method(n, "count_clients", RUBY_METHOD_FUNC(n_count_clients), 1);
    rb_define_method(n, "count_services", RUBY_METHOD_FUNC(n_count_services), 1);
    rb_define_private_method(n, "native_get_publishers_info_by_topic",
                             RUBY_METHOD_FUNC(n_info_by_topic<true>), 2);
    rb_define_private_method(n, "native_get_subscriptions_info_by_topic",
                             RUBY_METHOD_FUNC(n_info_by_topic<false>), 2);
    rb_define_method(n, "graph_event", RUBY_METHOD_FUNC(n_graph_event), 0);
    rb_define_method(n, "wait_for_graph_change", RUBY_METHOD_FUNC(n_wait_for_graph_change), 2);
  }
  // rclcpp::Node only (not in rclcpp_lifecycle::LifecycleNode).
  for (VALUE n : {N::klass, Wrap<rclcpp::node_interfaces::NodeGraphInterface>::klass}) {
    rb_define_method(n, "get_client_names_and_types_by_node",
                     RUBY_METHOD_FUNC(n_get_client_names_and_types_by_node), 2);
    rb_define_method(n, "get_publisher_names_and_types_by_node",
                     RUBY_METHOD_FUNC(n_get_publisher_names_and_types_by_node), 2);
    rb_define_method(n, "get_subscriber_names_and_types_by_node",
                     RUBY_METHOD_FUNC(n_get_subscriber_names_and_types_by_node), 2);
    rb_define_method(n, "node_names_and_namespaces", RUBY_METHOD_FUNC(n_node_names_and_namespaces), 0);
    rb_define_method(n, "node_names_with_enclaves", RUBY_METHOD_FUNC(n_node_names_with_enclaves), 0);
  }

  VALUE i = I::define("TopicEndpointInfo");
  rb_undef_alloc_func(i);
  rb_define_method(i, "node_name", RUBY_METHOD_FUNC(i_node_name), 0);
  rb_define_method(i, "node_namespace", RUBY_METHOD_FUNC(i_node_namespace), 0);
  rb_define_method(i, "topic_type", RUBY_METHOD_FUNC(i_topic_type), 0);
  rb_define_method(i, "endpoint_type", RUBY_METHOD_FUNC(i_endpoint_type), 0);
  rb_define_method(i, "endpoint_gid", RUBY_METHOD_FUNC(i_endpoint_gid), 0);
  rb_define_method(i, "qos_profile", RUBY_METHOD_FUNC(i_qos_profile), 0);
  rb_define_method(i, "topic_type_hash", RUBY_METHOD_FUNC(i_topic_type_hash), 0);

  VALUE ev = Ev::define("Event");
  rb_define_method(ev, "initialize", RUBY_METHOD_FUNC(ev_initialize), 0);
  rb_define_method(ev, "set", RUBY_METHOD_FUNC(ev_set), 0);
  rb_define_method(ev, "check?", RUBY_METHOD_FUNC(ev_check), 0);
  rb_define_method(ev, "check_and_clear", RUBY_METHOD_FUNC(ev_check_and_clear), 0);
}

}  // namespace rbros2

namespace rbros2
{
namespace
{

using TDI = Wrap<rclcpp::node_interfaces::NodeTypeDescriptionsInterface>;

VALUE n_node_type_descriptions_interface(VALUE self)
{
  return with_node(self, [](const auto & n) {
             return TDI::wrap(n->get_node_type_descriptions_interface());
           });
}

}  // namespace

// Node::get_node_type_descriptions_interface (serves ~/get_type_description).
void init_type_descriptions()
{
  VALUE tdi = TDI::define("NodeTypeDescriptionsInterface");
  rb_undef_alloc_func(tdi);
  rb_define_method(mNodeMethods, "node_type_descriptions_interface",
                   RUBY_METHOD_FUNC(n_node_type_descriptions_interface), 0);
}

}  // namespace rbros2
