// Executors (rclcpp::Executor and its implementations), ExecutorOptions and
// callback groups.
#include "rbros2.hpp"

#include <rclcpp/experimental/executors/events_executor/events_executor.hpp>

namespace rbros2
{
namespace
{

using EO = Wrap<rclcpp::ExecutorOptions>;
using E = Wrap<rclcpp::Executor>;
using G = Wrap<rclcpp::CallbackGroup>;

const EnumName<rclcpp::CallbackGroupType> kGroupTypes[] = {
  {"mutually_exclusive", rclcpp::CallbackGroupType::MutuallyExclusive},
  {"reentrant", rclcpp::CallbackGroupType::Reentrant}};

std::chrono::nanoseconds to_timeout(VALUE duration, int64_t default_ns)
{
  return NIL_P(duration) ? std::chrono::nanoseconds(default_ns) : to_nanoseconds(duration);
}

// ExecutorOptions

VALUE eo_initialize(VALUE self)
{
  EO::ptr(self) = guard([] {return std::make_shared<rclcpp::ExecutorOptions>();});
  return self;
}

VALUE eo_context(VALUE self) {return Wrap<rclcpp::Context>::wrap(EO::ref(self).context);}

VALUE eo_set_context(VALUE self, VALUE context)
{
  EO::ref(self).context = Wrap<rclcpp::Context>::ptr(context);
  return context;
}

VALUE eo_max_conditions(VALUE self) {return SIZET2NUM(EO::ref(self).max_conditions);}

VALUE eo_set_max_conditions(VALUE self, VALUE value)
{
  EO::ref(self).max_conditions = NUM2SIZET(value);
  return value;
}

// Executor

VALUE e_initialize(
  VALUE self, VALUE kind, VALUE options, VALUE threads, VALUE yield, VALUE timeout,
  VALUE separate_timers)
{
  auto o = NIL_P(options) ? rclcpp::ExecutorOptions() : EO::ref(options);
  ID k = rb_sym2id(kind);
  if (k == rb_intern("single_threaded")) {
    E::ptr(self) = guard([&] {return std::make_shared<rclcpp::executors::SingleThreadedExecutor>(o);});
  } else if (k == rb_intern("multi_threaded")) {
    auto n = NUM2SIZET(threads);
    auto y = RTEST(yield);
    auto t = to_timeout(timeout, -1);
    E::ptr(self) = guard([&] {
        return std::make_shared<rclcpp::executors::MultiThreadedExecutor>(o, n, y, t);
      });
  } else if (k == rb_intern("static_single_threaded")) {
    E::ptr(self) = guard([&] {
        return std::make_shared<rclcpp::executors::StaticSingleThreadedExecutor>(o);
      });
  } else {
    auto separate = RTEST(separate_timers);
    E::ptr(self) = guard([&] {
        using rclcpp::experimental::executors::EventsExecutor;
        using rclcpp::experimental::executors::SimpleEventsQueue;
        return std::make_shared<EventsExecutor>(std::make_unique<SimpleEventsQueue>(), separate, o);
      });
  }
  return self;
}

VALUE e_add_node(VALUE self, VALUE node, VALUE notify)
{
  auto & e = E::ref(self);
  auto n = node_base_interface(node);
  guard([&] {e.add_node(n, RTEST(notify));});
  return Qnil;
}

VALUE e_remove_node(VALUE self, VALUE node, VALUE notify)
{
  auto & e = E::ref(self);
  auto n = node_base_interface(node);
  guard([&] {e.remove_node(n, RTEST(notify));});
  return Qnil;
}

VALUE e_add_callback_group(VALUE self, VALUE group, VALUE node, VALUE notify)
{
  auto & e = E::ref(self);
  auto g = G::ptr(group);
  auto n = node_base_interface(node);
  guard([&] {e.add_callback_group(g, n, RTEST(notify));});
  return Qnil;
}

VALUE e_remove_callback_group(VALUE self, VALUE group, VALUE notify)
{
  auto & e = E::ref(self);
  auto g = G::ptr(group);
  guard([&] {e.remove_callback_group(g, RTEST(notify));});
  return Qnil;
}

VALUE groups_to_rb(const std::vector<rclcpp::CallbackGroup::WeakPtr> & groups)
{
  VALUE result = rb_ary_new();
  for (const auto & weak : groups) {
    if (auto g = weak.lock()) {rb_ary_push(result, G::wrap(g));}
  }
  return result;
}

VALUE e_all_callback_groups(VALUE self)
{
  auto & e = E::ref(self);
  return groups_to_rb(guard([&] {return e.get_all_callback_groups();}));
}

VALUE e_manually_added_callback_groups(VALUE self)
{
  auto & e = E::ref(self);
  return groups_to_rb(guard([&] {return e.get_manually_added_callback_groups();}));
}

VALUE e_automatically_added_callback_groups_from_nodes(VALUE self)
{
  auto & e = E::ref(self);
  return groups_to_rb(guard([&] {return e.get_automatically_added_callback_groups_from_nodes();}));
}

VALUE e_spin(VALUE self)
{
  auto e = E::ptr(self);
  bool threads = dynamic_cast<rclcpp::executors::MultiThreadedExecutor *>(e.get()) != nullptr;
  spin_executor(e, [](rclcpp::Executor & x) {x.spin();}, threads);
  return Qnil;
}

VALUE e_spin_some(VALUE self, VALUE max_duration)
{
  auto max = to_timeout(max_duration, 0);
  spin_executor(E::ptr(self), [max](rclcpp::Executor & x) {x.spin_some(max);});
  return Qnil;
}

VALUE e_spin_all(VALUE self, VALUE max_duration)
{
  auto max = to_nanoseconds(max_duration);
  spin_executor(E::ptr(self), [max](rclcpp::Executor & x) {x.spin_all(max);});
  return Qnil;
}

VALUE e_spin_once(VALUE self, VALUE timeout)
{
  auto t = to_timeout(timeout, -1);
  spin_executor(E::ptr(self), [t](rclcpp::Executor & x) {x.spin_once(t);});
  return Qnil;
}

VALUE e_spin_node_once(VALUE self, VALUE node, VALUE timeout)
{
  auto n = node_base_interface(node);
  auto t = to_timeout(timeout, -1);
  spin_executor(E::ptr(self), [&](rclcpp::Executor & x) {x.spin_node_once(n, t);});
  return Qnil;
}

VALUE e_spin_node_some(VALUE self, VALUE node)
{
  auto n = node_base_interface(node);
  spin_executor(E::ptr(self), [&](rclcpp::Executor & x) {x.spin_node_some(n);});
  return Qnil;
}

VALUE e_spin_node_all(VALUE self, VALUE node, VALUE max_duration)
{
  auto n = node_base_interface(node);
  auto max = to_nanoseconds(max_duration);
  spin_executor(E::ptr(self), [&](rclcpp::Executor & x) {x.spin_node_all(n, max);});
  return Qnil;
}

VALUE e_spin_until_future_complete(VALUE self, VALUE future, VALUE timeout)
{
  auto f = to_future_ref(future);
  auto t = to_timeout(timeout, -1);
  auto code = rclcpp::FutureReturnCode::INTERRUPTED;
  spin_executor(E::ptr(self), [&](rclcpp::Executor & x) {code = x.spin_until_future_complete(f, t);});
  return to_rb(code);
}

VALUE e_cancel(VALUE self)
{
  auto & e = E::ref(self);
  guard([&] {e.cancel();});
  return Qnil;
}

VALUE e_spinning(VALUE self) {return to_rb(E::ref(self).is_spinning());}

VALUE e_number_of_threads(VALUE self)
{
  auto * e = dynamic_cast<rclcpp::executors::MultiThreadedExecutor *>(&E::ref(self));
  if (!e) {rb_raise(eError, "not a multi-threaded executor");}
  return SIZET2NUM(e->get_number_of_threads());
}

// CallbackGroup

VALUE g_type(VALUE self) {return to_sym(kGroupTypes, G::ref(self).type());}
VALUE g_can_be_taken_from(VALUE self) {return to_rb(G::ref(self).can_be_taken_from().load());}

VALUE g_automatically_add_to_executor_with_node(VALUE self)
{
  return to_rb(G::ref(self).automatically_add_to_executor_with_node());
}

VALUE g_size(VALUE self) {return SIZET2NUM(G::ref(self).size());}

VALUE g_equal(VALUE self, VALUE other)
{
  return to_rb(rb_typeddata_is_kind_of(other, &G::type) && G::ptr(self) == G::ptr(other));
}

VALUE g_hash(VALUE self) {return ULL2NUM(reinterpret_cast<uintptr_t>(G::ptr(self).get()));}

// Node

VALUE n_create_callback_group(VALUE self, VALUE type, VALUE automatically_add)
{
  auto t = to_enum(kGroupTypes, type, "callback group type");
  return with_node(self, [&](const auto & node) {
             return G::wrap(guard([&] {return node->create_callback_group(t, RTEST(automatically_add));}));
           });
}

VALUE n_callback_groups(VALUE self)
{
  auto groups = with_node(self, [](const auto & node) {
        return guard([&] {
            std::vector<rclcpp::CallbackGroup::SharedPtr> result;
            node->for_each_callback_group([&](rclcpp::CallbackGroup::SharedPtr g) {result.push_back(g);});
            return result;
          });
      });
  VALUE result = rb_ary_new();
  for (const auto & g : groups) {rb_ary_push(result, G::wrap(g));}
  return result;
}

}  // namespace

rclcpp::CallbackGroupType to_callback_group_type(VALUE type)
{
  return to_enum(kGroupTypes, type, "callback group type");
}

rclcpp::CallbackGroup::SharedPtr to_callback_group(VALUE group)
{
  return NIL_P(group) ? nullptr : G::ptr(group);
}

void init_executor()
{
  VALUE eo = EO::define("ExecutorOptions");
  rb_define_method(eo, "initialize", RUBY_METHOD_FUNC(eo_initialize), 0);
  rb_define_method(eo, "context", RUBY_METHOD_FUNC(eo_context), 0);
  rb_define_method(eo, "context=", RUBY_METHOD_FUNC(eo_set_context), 1);
  rb_define_method(eo, "max_conditions", RUBY_METHOD_FUNC(eo_max_conditions), 0);
  rb_define_method(eo, "max_conditions=", RUBY_METHOD_FUNC(eo_set_max_conditions), 1);

  VALUE e = E::define("Executor");
  rb_define_private_method(e, "native_initialize", RUBY_METHOD_FUNC(e_initialize), 6);
  rb_define_private_method(e, "native_add_node", RUBY_METHOD_FUNC(e_add_node), 2);
  rb_define_private_method(e, "native_remove_node", RUBY_METHOD_FUNC(e_remove_node), 2);
  rb_define_private_method(e, "native_add_callback_group", RUBY_METHOD_FUNC(e_add_callback_group), 3);
  rb_define_private_method(e, "native_remove_callback_group", RUBY_METHOD_FUNC(e_remove_callback_group), 2);
  rb_define_method(e, "all_callback_groups", RUBY_METHOD_FUNC(e_all_callback_groups), 0);
  rb_define_method(e, "manually_added_callback_groups", RUBY_METHOD_FUNC(e_manually_added_callback_groups), 0);
  rb_define_method(e, "automatically_added_callback_groups_from_nodes",
                   RUBY_METHOD_FUNC(e_automatically_added_callback_groups_from_nodes), 0);
  rb_define_method(e, "spin", RUBY_METHOD_FUNC(e_spin), 0);
  rb_define_private_method(e, "native_spin_some", RUBY_METHOD_FUNC(e_spin_some), 1);
  rb_define_method(e, "spin_all", RUBY_METHOD_FUNC(e_spin_all), 1);
  rb_define_private_method(e, "native_spin_once", RUBY_METHOD_FUNC(e_spin_once), 1);
  rb_define_private_method(e, "native_spin_node_once", RUBY_METHOD_FUNC(e_spin_node_once), 2);
  rb_define_method(e, "spin_node_some", RUBY_METHOD_FUNC(e_spin_node_some), 1);
  rb_define_method(e, "spin_node_all", RUBY_METHOD_FUNC(e_spin_node_all), 2);
  rb_define_private_method(e, "native_spin_until_future_complete",
                           RUBY_METHOD_FUNC(e_spin_until_future_complete), 2);
  rb_define_method(e, "cancel", RUBY_METHOD_FUNC(e_cancel), 0);
  rb_define_method(e, "spinning?", RUBY_METHOD_FUNC(e_spinning), 0);
  rb_define_private_method(e, "native_number_of_threads", RUBY_METHOD_FUNC(e_number_of_threads), 0);

  VALUE g = G::define("CallbackGroup");
  rb_undef_alloc_func(g);
  rb_define_method(g, "type", RUBY_METHOD_FUNC(g_type), 0);
  rb_define_method(g, "can_be_taken_from?", RUBY_METHOD_FUNC(g_can_be_taken_from), 0);
  rb_define_method(g, "automatically_add_to_executor_with_node?",
                   RUBY_METHOD_FUNC(g_automatically_add_to_executor_with_node), 0);
  rb_define_method(g, "size", RUBY_METHOD_FUNC(g_size), 0);
  rb_define_method(g, "==", RUBY_METHOD_FUNC(g_equal), 1);
  rb_define_method(g, "eql?", RUBY_METHOD_FUNC(g_equal), 1);
  rb_define_method(g, "hash", RUBY_METHOD_FUNC(g_hash), 0);

  VALUE n = mNodeMethods;
  rb_define_private_method(n, "native_create_callback_group", RUBY_METHOD_FUNC(n_create_callback_group), 2);
  rb_define_private_method(n, "native_callback_groups", RUBY_METHOD_FUNC(n_callback_groups), 0);
}

}  // namespace rbros2
