// Timers (Node::create_wall_timer, Node::create_timer, rclcpp::create_timer,
// rclcpp::TimerBase) and rates (rclcpp::Rate, rclcpp::WallRate).
#include "rbros2.hpp"

namespace rbros2
{

// rclcpp::Rate and the clock it sleeps on (needed to interrupt sleep()).
struct RateHandle
{
  rclcpp::Clock::SharedPtr clock;
  std::shared_ptr<rclcpp::Rate> rate;
};

namespace
{

using T = Wrap<rclcpp::TimerBase>;
using R = Wrap<RateHandle>;
using C = Wrap<rclcpp::Clock>;
using D = Wrap<rclcpp::Duration>;

// TimerBase::get_clock() is newer than rclcpp 28.1.16 (the last Jazzy
// binaries for Windows); there the same clock is the protected clock_.
struct TimerClock : rclcpp::TimerBase
{
  template<class Timer>
  static auto get(const Timer & t, int) -> decltype(t.get_clock()) {return t.get_clock();}

  template<class Timer>
  static rclcpp::Clock::SharedPtr get(const Timer & t, long) {return t.*(&TimerClock::clock_);}
};

auto timer_callback(VALUE callback)
{
  auto cb = make_callback(callback);
  return [cb]() {(*cb)([] {return Qundef;});};
}

VALUE n_create_wall_timer(VALUE self, VALUE period, VALUE autostart, VALUE group, VALUE callback)
{
  auto g = to_callback_group(group);
  auto ns = to_nanoseconds(period);
  auto start = RTEST(autostart);
  auto cb = timer_callback(callback);
  return with_node(self, [&](const auto & node) {
             using NodeT = typename std::decay_t<decltype(node)>::element_type;
             return T::wrap(guard([&] {
                 if constexpr (std::is_same_v<NodeT, rclcpp::Node>) {
                   return std::static_pointer_cast<rclcpp::TimerBase>(
                     node->create_wall_timer(ns, cb, g, start));
                 } else {
                   // LifecycleNode::create_wall_timer has no autostart (Jazzy).
                   return std::static_pointer_cast<rclcpp::TimerBase>(node->create_wall_timer(ns, cb, g));
                 }
               }));
           });
}

VALUE n_create_timer(VALUE self, VALUE period, VALUE group, VALUE callback)
{
  auto g = to_callback_group(group);
  auto ns = to_nanoseconds(period);
  auto cb = timer_callback(callback);
  return with_node(self, [&](const auto & node) {
             return T::wrap(guard([&] {
                 return std::static_pointer_cast<rclcpp::TimerBase>(node->create_timer(ns, cb, g));
               }));
           });
}

VALUE m_create_timer(
  VALUE, VALUE node, VALUE clock, VALUE period, VALUE autostart, VALUE group, VALUE callback)
{
  auto g = to_callback_group(group);
  auto n = node_base_interface(node);
  auto timers = with_node(node, [](const auto & x) {return x->get_node_timers_interface();});
  auto c = C::ptr(clock);
  auto d = D::ref(period);
  auto start = RTEST(autostart);
  auto cb = timer_callback(callback);
  return T::wrap(guard([&] {
      return std::static_pointer_cast<rclcpp::TimerBase>(
        rclcpp::create_timer(n, timers, c, d, cb, g, start));
    }));
}

VALUE t_cancel(VALUE self)
{
  auto & t = T::ref(self);
  guard([&] {t.cancel();});
  return Qnil;
}

VALUE t_reset(VALUE self)
{
  auto & t = T::ref(self);
  guard([&] {t.reset();});
  return Qnil;
}

VALUE t_canceled(VALUE self)
{
  auto & t = T::ref(self);
  return to_rb(guard([&] {return t.is_canceled();}));
}

VALUE t_ready(VALUE self)
{
  auto & t = T::ref(self);
  return to_rb(guard([&] {return t.is_ready();}));
}

VALUE t_steady(VALUE self) {return to_rb(T::ref(self).is_steady());}

VALUE t_time_until_trigger(VALUE self)
{
  auto & t = T::ref(self);
  return D::wrap(rclcpp::Duration(guard([&] {return t.time_until_trigger();})));
}

VALUE t_clock(VALUE self) {return C::wrap(TimerClock::get(T::ref(self), 0));}

VALUE t_on_reset(VALUE self, VALUE callback)
{
  auto & t = T::ref(self);
  auto cb = make_callback(callback);
  guard([&] {
      t.set_on_reset_callback([cb](size_t count) {(*cb)([count] {return SIZET2NUM(count);});});
    });
  return Qnil;
}

VALUE t_clear_on_reset_callback(VALUE self)
{
  auto & t = T::ref(self);
  guard([&] {t.clear_on_reset_callback();});
  return Qnil;
}

// Rate

VALUE r_initialize(VALUE self, VALUE rate, VALUE clock)
{
  auto c = C::ptr(clock);
  bool by_period = rb_typeddata_is_kind_of(rate, &D::type);
  auto period = by_period ? D::ref(rate) : rclcpp::Duration(0, 0);
  double hz = by_period ? 0.0 : NUM2DBL(rate);
  R::ptr(self) = guard([&] {
      auto r = by_period ? std::make_shared<rclcpp::Rate>(period, c) :
      std::make_shared<rclcpp::Rate>(hz, c);
      return std::make_shared<RateHandle>(RateHandle{c, r});
    });
  return self;
}

VALUE r_sleep(VALUE self)
{
  auto h = R::ptr(self);
  return to_rb(guard([&] {
      return without_gvl([&] {return h->rate->sleep();},
      [](void * c) {static_cast<rclcpp::Clock *>(c)->cancel_sleep_or_wait();}, h->clock.get());
    }));
}

VALUE r_reset(VALUE self)
{
  auto & h = R::ref(self);
  guard([&] {h.rate->reset();});
  return Qnil;
}

VALUE r_period(VALUE self) {return D::wrap(rclcpp::Duration(R::ref(self).rate->period()));}
VALUE r_type(VALUE self) {return to_rb(R::ref(self).rate->get_type());}

}  // namespace

void init_timer()
{
  VALUE n = mNodeMethods;
  rb_define_private_method(n, "native_create_wall_timer", RUBY_METHOD_FUNC(n_create_wall_timer), 4);
  rb_define_private_method(n, "native_create_timer", RUBY_METHOD_FUNC(n_create_timer), 3);
  rb_define_module_function(mRbROS2, "native_create_timer", RUBY_METHOD_FUNC(m_create_timer), 6);

  VALUE t = T::define("Timer");
  rb_undef_alloc_func(t);
  rb_define_method(t, "cancel", RUBY_METHOD_FUNC(t_cancel), 0);
  rb_define_method(t, "reset", RUBY_METHOD_FUNC(t_reset), 0);
  rb_define_method(t, "canceled?", RUBY_METHOD_FUNC(t_canceled), 0);
  rb_define_method(t, "ready?", RUBY_METHOD_FUNC(t_ready), 0);
  rb_define_method(t, "steady?", RUBY_METHOD_FUNC(t_steady), 0);
  rb_define_method(t, "time_until_trigger", RUBY_METHOD_FUNC(t_time_until_trigger), 0);
  rb_define_method(t, "clock", RUBY_METHOD_FUNC(t_clock), 0);
  rb_define_private_method(t, "native_on_reset", RUBY_METHOD_FUNC(t_on_reset), 1);
  rb_define_method(t, "clear_on_reset_callback", RUBY_METHOD_FUNC(t_clear_on_reset_callback), 0);

  VALUE r = R::define("Rate");
  rb_define_private_method(r, "native_initialize", RUBY_METHOD_FUNC(r_initialize), 2);
  rb_define_method(r, "sleep", RUBY_METHOD_FUNC(r_sleep), 0);
  rb_define_method(r, "reset", RUBY_METHOD_FUNC(r_reset), 0);
  rb_define_method(r, "period", RUBY_METHOD_FUNC(r_period), 0);
  rb_define_method(r, "type", RUBY_METHOD_FUNC(r_type), 0);
}

}  // namespace rbros2
