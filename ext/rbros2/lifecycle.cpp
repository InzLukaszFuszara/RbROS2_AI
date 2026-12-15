// rclcpp_lifecycle bindings: LifecycleNode, State, Transition, managed
// entities and LifecyclePublisher.
//
// The node methods shared with rclcpp::Node are bound generically on
// RbROS2::NodeMethods (with_node). The virtual functions of LifecycleNode
// and ManagedEntityInterface are overridden by native subclasses that call
// the methods of the Ruby object through a dispatcher proc: the proc finds
// the object in a weak registry (by the address of the C++ object), so C++
// never holds the Ruby object and a collected object falls back to the C++
// base implementation.
#include "rbros2.hpp"

#include <rclcpp_lifecycle/lifecycle_publisher.hpp>
#include <rclcpp_lifecycle/managed_entity.hpp>

namespace rbros2
{

VALUE mLifecycle = Qnil;

namespace
{

namespace rl = rclcpp_lifecycle;

using LN = Wrap<rl::LifecycleNode>;
using St = Wrap<rl::State>;
using Tr = Wrap<rl::Transition>;
using ME = Wrap<rl::ManagedEntityInterface>;
using P = Wrap<rclcpp::GenericPublisher>;
using CallbackReturn = rl::node_interfaces::LifecycleNodeInterface::CallbackReturn;

const EnumName<CallbackReturn> kReturns[] = {
  {"success", CallbackReturn::SUCCESS},
  {"failure", CallbackReturn::FAILURE},
  {"error", CallbackReturn::ERROR}};

VALUE lifecycle_publisher_class = Qnil;

// Owning copies: State / Transition objects of the state machine point into
// rcl structures owned by the node.
rl::State own(const rl::State & s) {return rl::State(s.id(), s.label());}

rl::Transition own(const rl::Transition & t)
{
  return rl::Transition(t.id(), t.label(), own(t.start_state()), own(t.goal_state()));
}

VALUE wrap_state(const rl::State & s) {return St::wrap(std::make_shared<rl::State>(own(s)));}

VALUE wrap_transition(const rl::Transition & t)
{
  return Tr::wrap(std::make_shared<rl::Transition>(own(t)));
}

// Registry key of a native object.
VALUE key_of(const void * object) {return ULL2NUM(reinterpret_cast<uintptr_t>(object));}

// Calls method(arg) on the Ruby object registered for `object` through the
// dispatcher proc, which returns nil (object collected), [result] or the
// "Class: message" of a StandardError raised by the method. on_result runs
// with the result (GVL held, must not raise). Returns false when the object
// is gone (or Ruby is shutting down); throws std::runtime_error for a Ruby
// error, like a C++ callback throwing.
template<class F>
bool dispatch(
  const CallbackPtr & dispatcher, const void * object, const char * method,
  std::function<VALUE()> arg, F && on_result)
{
  bool handled = false;
  std::string error;
  (*dispatcher)([&] {
      VALUE a = arg ? arg() : Qnil;
      return rb_ary_new_from_args(3, key_of(object), ID2SYM(rb_intern(method)), a);
    }, [&](VALUE result) {
      if (NIL_P(result)) {return;}
      handled = true;
      if (RB_TYPE_P(result, T_STRING)) {
        error = to_str(result);
      } else {
        error = on_result(rb_ary_entry(result, 0));
      }
    });
  if (!error.empty()) {throw std::runtime_error(error);}
  return handled;
}

// :success / :failure / :error -> CallbackReturn (error text otherwise).
std::string to_callback_return(VALUE value, CallbackReturn & out)
{
  if (SYMBOL_P(value)) {
    for (const auto & n : kReturns) {
      if (rb_sym2id(value) == rb_intern(n.name)) {
        out = n.value;
        return {};
      }
    }
  }
  VALUE text = rb_inspect(value);
  return "ArgumentError: invalid lifecycle callback return value (expected :success, :failure "
         "or :error): " + to_str(text);
}

// rclcpp_lifecycle::LifecycleNode calling the on_* methods of the Ruby object.
class NativeLifecycleNode : public rl::LifecycleNode
{
public:
  NativeLifecycleNode(
    const std::string & name, const std::string & ns, const rclcpp::NodeOptions & options,
    bool enable_communication_interface, CallbackPtr dispatcher)
  : rl::LifecycleNode(name, ns, options, enable_communication_interface),
    dispatcher_(std::move(dispatcher)) {}

  CallbackReturn on_configure(const rl::State & s) override
  {
    return call("on_configure", s, [&] {return rl::LifecycleNode::on_configure(s);});
  }
  CallbackReturn on_cleanup(const rl::State & s) override
  {
    return call("on_cleanup", s, [&] {return rl::LifecycleNode::on_cleanup(s);});
  }
  CallbackReturn on_shutdown(const rl::State & s) override
  {
    return call("on_shutdown", s, [&] {return rl::LifecycleNode::on_shutdown(s);});
  }
  CallbackReturn on_activate(const rl::State & s) override
  {
    return call("on_activate", s, [&] {return rl::LifecycleNode::on_activate(s);});
  }
  CallbackReturn on_deactivate(const rl::State & s) override
  {
    return call("on_deactivate", s, [&] {return rl::LifecycleNode::on_deactivate(s);});
  }
  CallbackReturn on_error(const rl::State & s) override
  {
    return call("on_error", s, [&] {return rl::LifecycleNode::on_error(s);});
  }

  // LifecycleNode::on_activate / on_deactivate of the base class (super in Ruby).
  CallbackReturn base_on_activate(const rl::State & s) {return rl::LifecycleNode::on_activate(s);}
  CallbackReturn base_on_deactivate(const rl::State & s)
  {
    return rl::LifecycleNode::on_deactivate(s);
  }

  using rl::LifecycleNode::add_managed_entity;
  using rl::LifecycleNode::add_timer_handle;

private:
  template<class F>
  CallbackReturn call(const char * method, const rl::State & s, F && fallback)
  {
    auto ret = CallbackReturn::SUCCESS;
    bool handled = dispatch(
      dispatcher_, this, method, [&] {return wrap_state(s);},
      [&](VALUE value) {return to_callback_return(value, ret);});
    return handled ? ret : fallback();
  }

  CallbackPtr dispatcher_;
};

NativeLifecycleNode & native(VALUE self)
{
  auto * n = dynamic_cast<NativeLifecycleNode *>(&LN::ref(self));
  if (!n) {rb_raise(eError, "not an RbROS2 lifecycle node");}
  return *n;
}

// ManagedEntityInterface / SimpleManagedEntity calling the Ruby object.
template<class Base>
class NativeEntity : public Base
{
public:
  explicit NativeEntity(CallbackPtr dispatcher)
  : dispatcher_(std::move(dispatcher)) {}

  void on_activate() override
  {
    if (!call("on_activate")) {
      if constexpr (!std::is_abstract_v<Base>) {Base::on_activate();}
    }
  }

  void on_deactivate() override
  {
    if (!call("on_deactivate")) {
      if constexpr (!std::is_abstract_v<Base>) {Base::on_deactivate();}
    }
  }

private:
  bool call(const char * method)
  {
    return dispatch(dispatcher_, this, method, nullptr, [](VALUE) {return std::string();});
  }

  CallbackPtr dispatcher_;
};

// LifecyclePublisher<MessageT> for the gem's generic publisher: a
// SimpleManagedEntity that does not publish while inactive.
class LifecycleGenericPublisher : public rl::SimpleManagedEntity, public rclcpp::GenericPublisher
{
public:
  template<class ... Args>
  explicit LifecycleGenericPublisher(Args && ... args)
  : rclcpp::GenericPublisher(std::forward<Args>(args)...),
    logger_(rclcpp::get_logger("LifecyclePublisher")) {}

  void on_activate() override
  {
    rl::SimpleManagedEntity::on_activate();
    should_log_ = true;
  }

  // LifecyclePublisher::publish: false (and a warning once) when inactive.
  bool publish_allowed()
  {
    if (is_activated()) {return true;}
    if (should_log_) {
      RCLCPP_WARN(
        logger_, "Trying to publish message on the topic '%s', but the publisher is not activated",
        get_topic_name());
      should_log_ = false;
    }
    return false;
  }

private:
  bool should_log_ = true;
  rclcpp::Logger logger_;
};

LifecycleGenericPublisher & lifecycle_publisher(VALUE self)
{
  auto * p = dynamic_cast<LifecycleGenericPublisher *>(&P::ref(self));
  if (!p) {rb_raise(rb_eTypeError, "not a lifecycle publisher");}
  return *p;
}

std::shared_ptr<rl::ManagedEntityInterface> to_managed_entity(VALUE entity)
{
  if (rb_typeddata_is_kind_of(entity, &P::type)) {
    lifecycle_publisher(entity);
    return std::dynamic_pointer_cast<rl::ManagedEntityInterface>(P::ptr(entity));
  }
  ME::ref(entity);
  return ME::ptr(entity);
}

// State

VALUE st_initialize(int argc, VALUE * argv, VALUE self)
{
  VALUE id, label;
  rb_scan_args(argc, argv, "02", &id, &label);
  if (NIL_P(id) != NIL_P(label)) {rb_raise(rb_eArgError, "give both id and label, or neither");}
  if (NIL_P(id)) {
    St::ptr(self) = guard([] {return std::make_shared<rl::State>();});
  } else {
    auto i = static_cast<uint8_t>(NUM2UINT(id));
    auto l = to_str(label);
    St::ptr(self) = guard([&] {return std::make_shared<rl::State>(i, l);});
  }
  return self;
}

VALUE st_id(VALUE self)
{
  auto & s = St::ref(self);
  return UINT2NUM(guard([&] {return s.id();}));
}

VALUE st_label(VALUE self)
{
  auto & s = St::ref(self);
  return to_rb(guard([&] {return s.label();}));
}

VALUE st_initialize_copy(VALUE self, VALUE other)
{
  const auto & o = St::ref(other);
  St::ptr(self) = guard([&] {return std::make_shared<rl::State>(o);});
  return self;
}

// Transition

VALUE tr_initialize(int argc, VALUE * argv, VALUE self)
{
  VALUE id, label, start, goal;
  rb_scan_args(argc, argv, "13", &id, &label, &start, &goal);
  auto i = static_cast<uint8_t>(NUM2UINT(id));
  auto l = NIL_P(label) ? std::string() : to_str(label);
  if (NIL_P(start) != NIL_P(goal)) {rb_raise(rb_eArgError, "give both start_state and goal_state");}
  if (NIL_P(start)) {
    Tr::ptr(self) = guard([&] {return std::make_shared<rl::Transition>(i, l);});
  } else {
    rl::State s = St::ref(start);
    rl::State g = St::ref(goal);
    Tr::ptr(self) = guard([&] {
        return std::make_shared<rl::Transition>(i, l, std::move(s), std::move(g));
      });
  }
  return self;
}

VALUE tr_id(VALUE self)
{
  auto & t = Tr::ref(self);
  return UINT2NUM(guard([&] {return t.id();}));
}

VALUE tr_label(VALUE self)
{
  auto & t = Tr::ref(self);
  return to_rb(guard([&] {return t.label();}));
}

VALUE tr_start_state(VALUE self)
{
  auto & t = Tr::ref(self);
  return wrap_state(guard([&] {return t.start_state();}));
}

VALUE tr_goal_state(VALUE self)
{
  auto & t = Tr::ref(self);
  return wrap_state(guard([&] {return t.goal_state();}));
}

VALUE tr_initialize_copy(VALUE self, VALUE other)
{
  const auto & o = Tr::ref(other);
  Tr::ptr(self) = guard([&] {return std::make_shared<rl::Transition>(o);});
  return self;
}

// LifecycleNode

VALUE ln_initialize(
  VALUE self, VALUE name, VALUE ns, VALUE options, VALUE enable_communication_interface,
  VALUE dispatcher)
{
  auto n = to_str(name);
  auto s = to_str(ns);
  auto o = NIL_P(options) ? rclcpp::NodeOptions() : Wrap<rclcpp::NodeOptions>::ref(options);
  bool enable = RTEST(enable_communication_interface);
  auto d = make_callback(dispatcher);
  LN::ptr(self) = guard([&] {
      return std::make_shared<NativeLifecycleNode>(n, s, o, enable, d);
    });
  return key_of(&native(self));
}

VALUE ln_current_state(VALUE self)
{
  auto & n = LN::ref(self);
  return wrap_state(guard([&] {return own(n.get_current_state());}));
}

template<class T>
VALUE to_array(const std::vector<T> & items)
{
  VALUE out = rb_ary_new_capa(static_cast<long>(items.size()));
  for (const auto & item : items) {
    if constexpr (std::is_same_v<T, rl::State>) {
      rb_ary_push(out, wrap_state(item));
    } else {
      rb_ary_push(out, wrap_transition(item));
    }
  }
  return out;
}

VALUE ln_available_states(VALUE self)
{
  auto & n = LN::ref(self);
  return to_array(guard([&] {return n.get_available_states();}));
}

VALUE ln_available_transitions(VALUE self)
{
  auto & n = LN::ref(self);
  return to_array(guard([&] {return n.get_available_transitions();}));
}

VALUE ln_transition_graph(VALUE self)
{
  auto & n = LN::ref(self);
  return to_array(guard([&] {return n.get_transition_graph();}));
}

// [State, Symbol] of a transition with the callback return code.
template<class F>
VALUE transition_result(F && f)
{
  auto code = CallbackReturn::SUCCESS;
  auto state = guard([&] {return own(f(code));});
  return rb_assoc_new(wrap_state(state), to_sym(kReturns, code));
}

VALUE ln_trigger_transition(VALUE self, VALUE transition)
{
  auto & n = LN::ref(self);
  if (rb_typeddata_is_kind_of(transition, &Tr::type)) {
    rl::Transition t = Tr::ref(transition);
    return transition_result([&](CallbackReturn & c) -> const rl::State & {
               return n.trigger_transition(t, c);
             });
  }
  auto id = static_cast<uint8_t>(NUM2UINT(transition));
  return transition_result([&](CallbackReturn & c) -> const rl::State & {
             return n.trigger_transition(id, c);
           });
}

#define RBROS2_PRIMARY_TRANSITION(name) \
  VALUE ln_ ## name(VALUE self) \
  { \
    auto & n = LN::ref(self); \
    return transition_result([&](CallbackReturn & c) -> const rl::State & {return n.name(c);}); \
  }

RBROS2_PRIMARY_TRANSITION(configure)
RBROS2_PRIMARY_TRANSITION(cleanup)
RBROS2_PRIMARY_TRANSITION(activate)
RBROS2_PRIMARY_TRANSITION(deactivate)
RBROS2_PRIMARY_TRANSITION(shutdown)

// Ruby proc -> std::function<CallbackReturn(const State &)>; the proc
// follows the dispatcher protocol ([result] or an error text).
std::function<CallbackReturn(const rl::State &)> transition_callback(VALUE proc)
{
  auto cb = make_callback(proc);
  return [cb](const rl::State & s) {
           auto ret = CallbackReturn::SUCCESS;
           std::string error;
           (*cb)([&] {return wrap_state(s);}, [&](VALUE result) {
             if (RB_TYPE_P(result, T_STRING)) {
               error = to_str(result);
             } else {
               error = to_callback_return(rb_ary_entry(result, 0), ret);
             }
           });
           if (!error.empty()) {throw std::runtime_error(error);}
           return ret;
         };
}

#define RBROS2_REGISTER(name) \
  VALUE ln_register_ ## name(VALUE self, VALUE proc) \
  { \
    auto & n = LN::ref(self); \
    auto f = transition_callback(proc); \
    return to_rb(guard([&] {return n.register_ ## name(f);})); \
  }

RBROS2_REGISTER(on_configure)
RBROS2_REGISTER(on_cleanup)
RBROS2_REGISTER(on_shutdown)
RBROS2_REGISTER(on_activate)
RBROS2_REGISTER(on_deactivate)
RBROS2_REGISTER(on_error)

VALUE ln_base_on_activate(VALUE self, VALUE state)
{
  auto & n = native(self);
  const auto & s = St::ref(state);
  return to_sym(kReturns, guard([&] {return n.base_on_activate(s);}));
}

VALUE ln_base_on_deactivate(VALUE self, VALUE state)
{
  auto & n = native(self);
  const auto & s = St::ref(state);
  return to_sym(kReturns, guard([&] {return n.base_on_deactivate(s);}));
}

VALUE ln_add_managed_entity(VALUE self, VALUE entity)
{
  auto & n = native(self);
  auto e = to_managed_entity(entity);
  guard([&] {n.add_managed_entity(e);});
  return Qnil;
}

VALUE ln_add_timer_handle(VALUE self, VALUE timer)
{
  auto & n = native(self);
  auto t = Wrap<rclcpp::TimerBase>::ptr(timer);
  guard([&] {n.add_timer_handle(t);});
  return Qnil;
}

// LifecycleNode::create_publisher: rclcpp::create_publisher with a
// LifecyclePublisher, added to the managed entities.
VALUE ln_create_publisher(
  VALUE self, VALUE msg_class, VALUE type, VALUE topic, VALUE qos, VALUE options)
{
  auto & n = native(self);
  auto t = to_str(type);
  auto name = to_str(topic);
  const auto & q = Wrap<rclcpp::QoS>::ref(qos);
  auto o = NIL_P(options) ? rclcpp::PublisherOptions() :
    Wrap<rclcpp::PublisherOptions>::ref(options);
  auto publisher = guard([&] {
      auto topics = n.get_node_topics_interface();
      auto actual = publisher_qos(n.get_node_parameters_interface(), topics, name, q, o);
      auto p = std::make_shared<LifecycleGenericPublisher>(
        topics->get_node_base_interface(), typesupport_library(t, "rosidl_typesupport_cpp"), name,
        t, actual, o);
      topics->add_publisher(p, o.callback_group);
      n.add_managed_entity(p);
      return p;
    });
  VALUE v = P::alloc(lifecycle_publisher_class);
  P::ptr(v) = publisher;
  rb_ivar_set(v, rb_intern("@message_type"), msg_class);
  return v;
}

// Managed entities

template<class Base>
VALUE me_initialize(VALUE self, VALUE dispatcher)
{
  auto d = make_callback(dispatcher);
  auto entity = guard([&] {return std::make_shared<NativeEntity<Base>>(d);});
  ME::ptr(self) = entity;
  return key_of(entity.get());
}

rl::SimpleManagedEntity & simple_entity(VALUE self)
{
  auto * e = dynamic_cast<rl::SimpleManagedEntity *>(&ME::ref(self));
  if (!e) {rb_raise(rb_eTypeError, "not a SimpleManagedEntity");}
  return *e;
}

VALUE sme_base_on_activate(VALUE self)
{
  auto & e = simple_entity(self);
  e.rl::SimpleManagedEntity::on_activate();
  return Qnil;
}

VALUE sme_base_on_deactivate(VALUE self)
{
  auto & e = simple_entity(self);
  e.rl::SimpleManagedEntity::on_deactivate();
  return Qnil;
}

VALUE sme_activated(VALUE self) {return to_rb(simple_entity(self).is_activated());}

// LifecyclePublisher

VALUE lp_on_activate(VALUE self)
{
  lifecycle_publisher(self).on_activate();
  return Qnil;
}

VALUE lp_on_deactivate(VALUE self)
{
  lifecycle_publisher(self).on_deactivate();
  return Qnil;
}

VALUE lp_activated(VALUE self) {return to_rb(lifecycle_publisher(self).is_activated());}

VALUE lp_publish_allowed(VALUE self)
{
  auto & p = lifecycle_publisher(self);
  return to_rb(guard([&] {return p.publish_allowed();}));
}

}  // namespace

void init_lifecycle()
{
  mLifecycle = rb_define_module_under(mRbROS2, "Lifecycle");

  VALUE st = St::define("State", mLifecycle);
  rb_define_method(st, "initialize", RUBY_METHOD_FUNC(st_initialize), -1);
  rb_define_method(st, "initialize_copy", RUBY_METHOD_FUNC(st_initialize_copy), 1);
  rb_define_method(st, "id", RUBY_METHOD_FUNC(st_id), 0);
  rb_define_method(st, "label", RUBY_METHOD_FUNC(st_label), 0);

  VALUE tr = Tr::define("Transition", mLifecycle);
  rb_define_method(tr, "initialize", RUBY_METHOD_FUNC(tr_initialize), -1);
  rb_define_method(tr, "initialize_copy", RUBY_METHOD_FUNC(tr_initialize_copy), 1);
  rb_define_method(tr, "id", RUBY_METHOD_FUNC(tr_id), 0);
  rb_define_method(tr, "label", RUBY_METHOD_FUNC(tr_label), 0);
  rb_define_method(tr, "start_state", RUBY_METHOD_FUNC(tr_start_state), 0);
  rb_define_method(tr, "goal_state", RUBY_METHOD_FUNC(tr_goal_state), 0);

  VALUE ln = LN::define("LifecycleNode", mLifecycle);
  rb_include_module(ln, mNodeMethods);
  rb_define_private_method(ln, "native_initialize", RUBY_METHOD_FUNC(ln_initialize), 5);
  rb_define_method(ln, "current_state", RUBY_METHOD_FUNC(ln_current_state), 0);
  rb_define_method(ln, "available_states", RUBY_METHOD_FUNC(ln_available_states), 0);
  rb_define_method(ln, "available_transitions", RUBY_METHOD_FUNC(ln_available_transitions), 0);
  rb_define_method(ln, "transition_graph", RUBY_METHOD_FUNC(ln_transition_graph), 0);
  rb_define_private_method(ln, "native_trigger_transition", RUBY_METHOD_FUNC(ln_trigger_transition), 1);
  rb_define_private_method(ln, "native_configure", RUBY_METHOD_FUNC(ln_configure), 0);
  rb_define_private_method(ln, "native_cleanup", RUBY_METHOD_FUNC(ln_cleanup), 0);
  rb_define_private_method(ln, "native_activate", RUBY_METHOD_FUNC(ln_activate), 0);
  rb_define_private_method(ln, "native_deactivate", RUBY_METHOD_FUNC(ln_deactivate), 0);
  rb_define_private_method(ln, "native_shutdown", RUBY_METHOD_FUNC(ln_shutdown), 0);
#define RBROS2_DEFINE_REGISTER(name) \
  rb_define_private_method(ln, "native_register_" #name, RUBY_METHOD_FUNC(ln_register_ ## name), 1);
  RBROS2_DEFINE_REGISTER(on_configure)
  RBROS2_DEFINE_REGISTER(on_cleanup)
  RBROS2_DEFINE_REGISTER(on_shutdown)
  RBROS2_DEFINE_REGISTER(on_activate)
  RBROS2_DEFINE_REGISTER(on_deactivate)
  RBROS2_DEFINE_REGISTER(on_error)
  rb_define_private_method(ln, "native_base_on_activate", RUBY_METHOD_FUNC(ln_base_on_activate), 1);
  rb_define_private_method(ln, "native_base_on_deactivate", RUBY_METHOD_FUNC(ln_base_on_deactivate), 1);
  rb_define_protected_method(ln, "add_managed_entity", RUBY_METHOD_FUNC(ln_add_managed_entity), 1);
  rb_define_protected_method(ln, "add_timer_handle", RUBY_METHOD_FUNC(ln_add_timer_handle), 1);
  rb_define_private_method(ln, "native_create_lifecycle_publisher",
                           RUBY_METHOD_FUNC(ln_create_publisher), 5);

  VALUE me = ME::define("ManagedEntityInterface", mLifecycle);
  rb_define_private_method(me, "native_initialize",
                           RUBY_METHOD_FUNC(me_initialize<rl::ManagedEntityInterface>), 1);

  VALUE sme = rb_define_class_under(mLifecycle, "SimpleManagedEntity", me);
  rb_define_private_method(sme, "native_initialize",
                           RUBY_METHOD_FUNC(me_initialize<rl::SimpleManagedEntity>), 1);
  rb_define_private_method(sme, "native_base_on_activate", RUBY_METHOD_FUNC(sme_base_on_activate), 0);
  rb_define_private_method(sme, "native_base_on_deactivate", RUBY_METHOD_FUNC(sme_base_on_deactivate), 0);
  rb_define_method(sme, "activated?", RUBY_METHOD_FUNC(sme_activated), 0);

  lifecycle_publisher_class = rb_define_class_under(mLifecycle, "LifecyclePublisher", P::klass);
  rb_define_method(lifecycle_publisher_class, "on_activate", RUBY_METHOD_FUNC(lp_on_activate), 0);
  rb_define_method(lifecycle_publisher_class, "on_deactivate", RUBY_METHOD_FUNC(lp_on_deactivate), 0);
  rb_define_method(lifecycle_publisher_class, "activated?", RUBY_METHOD_FUNC(lp_activated), 0);
  rb_define_private_method(lifecycle_publisher_class, "native_publish_allowed",
                           RUBY_METHOD_FUNC(lp_publish_allowed), 0);
}

}  // namespace rbros2
