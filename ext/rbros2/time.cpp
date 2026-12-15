// rclcpp::Duration, rclcpp::Time and rclcpp::Clock bindings.
#include "rbros2.hpp"

namespace rbros2
{
namespace
{

using D = Wrap<rclcpp::Duration>;
using T = Wrap<rclcpp::Time>;
using C = Wrap<rclcpp::Clock>;

VALUE cmp(bool lt, bool eq) {return INT2FIX(eq ? 0 : (lt ? -1 : 1));}

// Duration

VALUE d_initialize(VALUE self, VALUE sec, VALUE nsec)
{
  auto s = NUM2INT(sec);
  auto ns = NUM2UINT(nsec);
  D::ptr(self) = guard([&] {return std::make_shared<rclcpp::Duration>(s, ns);});
  return self;
}

VALUE d_from_seconds(VALUE, VALUE sec)
{
  auto s = NUM2DBL(sec);
  return D::wrap(guard([&] {return rclcpp::Duration::from_seconds(s);}));
}

VALUE d_from_nanoseconds(VALUE, VALUE nsec)
{
  auto ns = NUM2LL(nsec);
  return D::wrap(guard([&] {return rclcpp::Duration::from_nanoseconds(ns);}));
}

VALUE d_max(VALUE) {return D::wrap(rclcpp::Duration::max());}
VALUE d_nanoseconds(VALUE self) {return LL2NUM(D::ref(self).nanoseconds());}
VALUE d_seconds(VALUE self) {return DBL2NUM(D::ref(self).seconds());}

VALUE d_plus(VALUE self, VALUE other)
{
  const auto & a = D::ref(self);
  const auto & b = D::ref(other);
  return D::wrap(guard([&] {return a + b;}));
}

VALUE d_minus(VALUE self, VALUE other)
{
  const auto & a = D::ref(self);
  const auto & b = D::ref(other);
  return D::wrap(guard([&] {return a - b;}));
}

VALUE d_times(VALUE self, VALUE scale)
{
  const auto & a = D::ref(self);
  auto k = NUM2DBL(scale);
  return D::wrap(guard([&] {return a * k;}));
}

VALUE d_cmp(VALUE self, VALUE other)
{
  if (!rb_typeddata_is_kind_of(other, &D::type)) {return Qnil;}
  const auto & a = D::ref(self);
  const auto & b = D::ref(other);
  return cmp(a < b, a == b);
}

VALUE d_to_msg(VALUE self)
{
  builtin_interfaces::msg::Duration msg = D::ref(self);
  return rb_ary_new_from_args(2, INT2NUM(msg.sec), UINT2NUM(msg.nanosec));
}

VALUE d_from_msg(VALUE, VALUE sec, VALUE nanosec)
{
  builtin_interfaces::msg::Duration msg;
  msg.sec = NUM2INT(sec);
  msg.nanosec = NUM2UINT(nanosec);
  return D::wrap(guard([&] {return rclcpp::Duration(msg);}));
}

// Time

VALUE t_initialize(VALUE self, VALUE sec, VALUE nsec, VALUE clock_type)
{
  auto s = NUM2INT(sec);
  auto ns = NUM2UINT(nsec);
  auto type = to_clock_type(clock_type);
  T::ptr(self) = guard([&] {return std::make_shared<rclcpp::Time>(s, ns, type);});
  return self;
}

VALUE t_max(VALUE, VALUE clock_type)
{
  auto type = to_clock_type(clock_type);
  return T::wrap(rclcpp::Time::max(type));
}

VALUE t_nanoseconds(VALUE self) {return LL2NUM(T::ref(self).nanoseconds());}
VALUE t_seconds(VALUE self) {return DBL2NUM(T::ref(self).seconds());}
VALUE t_clock_type(VALUE self) {return to_rb(T::ref(self).get_clock_type());}

VALUE t_plus(VALUE self, VALUE duration)
{
  const auto & t = T::ref(self);
  const auto & d = D::ref(duration);
  return T::wrap(guard([&] {return t + d;}));
}

VALUE t_minus(VALUE self, VALUE other)
{
  const auto & t = T::ref(self);
  if (rb_typeddata_is_kind_of(other, &T::type)) {
    const auto & o = T::ref(other);
    return D::wrap(guard([&] {return t - o;}));
  }
  const auto & d = D::ref(other);
  return T::wrap(guard([&] {return t - d;}));
}

VALUE t_cmp(VALUE self, VALUE other)
{
  if (!rb_typeddata_is_kind_of(other, &T::type)) {return Qnil;}
  const auto & a = T::ref(self);
  const auto & b = T::ref(other);
  return guard([&] {return cmp(a < b, a == b);});
}

VALUE t_to_msg(VALUE self)
{
  const auto & t = T::ref(self);
  auto msg = guard([&] {return static_cast<builtin_interfaces::msg::Time>(t);});
  return rb_ary_new_from_args(2, INT2NUM(msg.sec), UINT2NUM(msg.nanosec));
}

VALUE t_from_msg(VALUE, VALUE sec, VALUE nanosec, VALUE clock_type)
{
  builtin_interfaces::msg::Time msg;
  msg.sec = NUM2INT(sec);
  msg.nanosec = NUM2UINT(nanosec);
  auto type = to_clock_type(clock_type);
  return T::wrap(guard([&] {return rclcpp::Time(msg, type);}));
}

// Clock

VALUE c_initialize(VALUE self, VALUE clock_type)
{
  auto type = to_clock_type(clock_type);
  C::ptr(self) = guard([&] {return std::make_shared<rclcpp::Clock>(type);});
  return self;
}

VALUE c_now(VALUE self)
{
  auto & c = C::ref(self);
  return T::wrap(guard([&] {return c.now();}));
}

VALUE c_clock_type(VALUE self) {return to_rb(C::ref(self).get_clock_type());}

VALUE c_ros_time_is_active(VALUE self)
{
  auto & c = C::ref(self);
  return to_rb(guard([&] {return c.ros_time_is_active();}));
}

VALUE c_started(VALUE self)
{
  auto & c = C::ref(self);
  return to_rb(guard([&] {return c.started();}));
}

void cancel(void * clock) {static_cast<rclcpp::Clock *>(clock)->cancel_sleep_or_wait();}

VALUE c_sleep_until(VALUE self, VALUE until, VALUE context)
{
  auto clock = C::ptr(self);
  auto t = T::ref(until);
  auto ctx = to_context(context);
  return to_rb(guard([&] {
      return without_gvl([&] {return clock->sleep_until(t, ctx);}, cancel, clock.get());
    }));
}

VALUE c_sleep_for(VALUE self, VALUE duration, VALUE context)
{
  auto clock = C::ptr(self);
  auto d = D::ref(duration);
  auto ctx = to_context(context);
  return to_rb(guard([&] {
      return without_gvl([&] {return clock->sleep_for(d, ctx);}, cancel, clock.get());
    }));
}

VALUE c_wait_until_started(VALUE self, VALUE timeout, VALUE context)
{
  auto clock = C::ptr(self);
  auto ctx = to_context(context);
  if (NIL_P(timeout)) {
    return to_rb(guard([&] {
        return without_gvl([&] {return clock->wait_until_started(ctx);}, cancel, clock.get());
      }));
  }
  auto d = D::ref(timeout);
  return to_rb(guard([&] {
      return without_gvl([&] {return clock->wait_until_started(d, ctx);}, cancel, clock.get());
    }));
}

VALUE c_cancel_sleep_or_wait(VALUE self)
{
  auto & c = C::ref(self);
  guard([&] {c.cancel_sleep_or_wait();});
  return Qnil;
}

}  // namespace

void init_time()
{
  VALUE d = D::define("Duration");
  rb_define_private_method(d, "native_initialize", RUBY_METHOD_FUNC(d_initialize), 2);
  rb_define_singleton_method(d, "from_seconds", RUBY_METHOD_FUNC(d_from_seconds), 1);
  rb_define_singleton_method(d, "from_nanoseconds", RUBY_METHOD_FUNC(d_from_nanoseconds), 1);
  rb_define_singleton_method(d, "max", RUBY_METHOD_FUNC(d_max), 0);
  rb_define_method(d, "nanoseconds", RUBY_METHOD_FUNC(d_nanoseconds), 0);
  rb_define_method(d, "seconds", RUBY_METHOD_FUNC(d_seconds), 0);
  rb_define_method(d, "+", RUBY_METHOD_FUNC(d_plus), 1);
  rb_define_method(d, "-", RUBY_METHOD_FUNC(d_minus), 1);
  rb_define_method(d, "*", RUBY_METHOD_FUNC(d_times), 1);
  rb_define_method(d, "<=>", RUBY_METHOD_FUNC(d_cmp), 1);
  rb_define_private_method(d, "native_to_msg", RUBY_METHOD_FUNC(d_to_msg), 0);
  rb_define_singleton_method(d, "native_from_msg", RUBY_METHOD_FUNC(d_from_msg), 2);

  VALUE t = T::define("Time");
  rb_define_private_method(t, "native_initialize", RUBY_METHOD_FUNC(t_initialize), 3);
  rb_define_singleton_method(t, "native_max", RUBY_METHOD_FUNC(t_max), 1);
  rb_define_method(t, "nanoseconds", RUBY_METHOD_FUNC(t_nanoseconds), 0);
  rb_define_method(t, "seconds", RUBY_METHOD_FUNC(t_seconds), 0);
  rb_define_method(t, "clock_type", RUBY_METHOD_FUNC(t_clock_type), 0);
  rb_define_method(t, "+", RUBY_METHOD_FUNC(t_plus), 1);
  rb_define_method(t, "-", RUBY_METHOD_FUNC(t_minus), 1);
  rb_define_method(t, "<=>", RUBY_METHOD_FUNC(t_cmp), 1);
  rb_define_private_method(t, "native_to_msg", RUBY_METHOD_FUNC(t_to_msg), 0);
  rb_define_singleton_method(t, "native_from_msg", RUBY_METHOD_FUNC(t_from_msg), 3);

  VALUE c = C::define("Clock");
  rb_define_private_method(c, "native_initialize", RUBY_METHOD_FUNC(c_initialize), 1);
  rb_define_method(c, "now", RUBY_METHOD_FUNC(c_now), 0);
  rb_define_method(c, "clock_type", RUBY_METHOD_FUNC(c_clock_type), 0);
  rb_define_method(c, "ros_time_is_active?", RUBY_METHOD_FUNC(c_ros_time_is_active), 0);
  rb_define_method(c, "started?", RUBY_METHOD_FUNC(c_started), 0);
  rb_define_private_method(c, "native_sleep_until", RUBY_METHOD_FUNC(c_sleep_until), 2);
  rb_define_private_method(c, "native_sleep_for", RUBY_METHOD_FUNC(c_sleep_for), 2);
  rb_define_private_method(c, "native_wait_until_started", RUBY_METHOD_FUNC(c_wait_until_started), 2);
  rb_define_method(c, "cancel_sleep_or_wait", RUBY_METHOD_FUNC(c_cancel_sleep_or_wait), 0);
}

}  // namespace rbros2
