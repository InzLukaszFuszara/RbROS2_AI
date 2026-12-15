// rclcpp::TimeSource and clock jump callbacks (Clock::create_jump_callback).
#include "rbros2.hpp"

#include <rclcpp/time_source.hpp>

namespace rbros2
{
namespace
{

using TS = Wrap<rclcpp::TimeSource>;
using N = Wrap<rclcpp::Node>;
using C = Wrap<rclcpp::Clock>;
using Q = Wrap<rclcpp::QoS>;
using J = Wrap<rclcpp::JumpHandler>;
using D = Wrap<rclcpp::Duration>;

const EnumName<rcl_clock_change_t> kClockChanges[] = {
  {"ros_time_no_change", RCL_ROS_TIME_NO_CHANGE},
  {"ros_time_activated", RCL_ROS_TIME_ACTIVATED},
  {"ros_time_deactivated", RCL_ROS_TIME_DEACTIVATED},
  {"system_time_no_change", RCL_SYSTEM_TIME_NO_CHANGE}};

VALUE ts_initialize(VALUE self, VALUE node, VALUE qos, VALUE use_clock_thread)
{
  const auto & q = Q::ref(qos);
  bool thread = RTEST(use_clock_thread);
  auto n = NIL_P(node) ? nullptr : N::ptr(node);
  TS::ptr(self) = guard([&] {
      return n ? std::make_shared<rclcpp::TimeSource>(n, q, thread) :
      std::make_shared<rclcpp::TimeSource>(q, thread);
    });
  return self;
}

VALUE ts_attach_node(VALUE self, VALUE node)
{
  auto & ts = TS::ref(self);
  auto n = N::ptr(node);
  guard([&] {ts.attachNode(n);});
  return Qnil;
}

VALUE ts_detach_node(VALUE self)
{
  auto & ts = TS::ref(self);
  guard([&] {ts.detachNode();});
  return Qnil;
}

VALUE ts_attach_clock(VALUE self, VALUE clock)
{
  auto & ts = TS::ref(self);
  auto c = C::ptr(clock);
  guard([&] {ts.attachClock(c);});
  return Qnil;
}

VALUE ts_detach_clock(VALUE self, VALUE clock)
{
  auto & ts = TS::ref(self);
  auto c = C::ptr(clock);
  guard([&] {ts.detachClock(c);});
  return Qnil;
}

VALUE ts_use_clock_thread(VALUE self) {return to_rb(TS::ref(self).get_use_clock_thread());}

VALUE ts_set_use_clock_thread(VALUE self, VALUE value)
{
  TS::ref(self).set_use_clock_thread(RTEST(value));
  return value;
}

VALUE ts_clock_thread_is_joinable(VALUE self) {return to_rb(TS::ref(self).clock_thread_is_joinable());}

// Clock::create_jump_callback(pre, post, threshold)
VALUE c_create_jump_callback(
  VALUE self, VALUE on_clock_change, VALUE min_forward, VALUE min_backward, VALUE pre, VALUE post)
{
  auto & clock = C::ref(self);
  rcl_jump_threshold_t threshold;
  threshold.on_clock_change = RTEST(on_clock_change);
  threshold.min_forward.nanoseconds = to_nanoseconds(min_forward).count();
  threshold.min_backward.nanoseconds = to_nanoseconds(min_backward).count();
  rclcpp::JumpHandler::pre_callback_t pre_cb = nullptr;
  rclcpp::JumpHandler::post_callback_t post_cb = nullptr;
  if (!NIL_P(pre)) {pre_cb = RubyFunction{make_callback(pre)};}
  if (!NIL_P(post)) {
    auto cb = make_callback(post);
    post_cb = [cb](const rcl_time_jump_t & jump) {
        (*cb)([&] {
          return rb_assoc_new(to_sym(kClockChanges, jump.clock_change),
          D::wrap(rclcpp::Duration::from_nanoseconds(jump.delta.nanoseconds)));
        });
      };
  }
  return J::wrap(guard([&] {return clock.create_jump_callback(pre_cb, post_cb, threshold);}));
}

}  // namespace

void init_time_source()
{
  VALUE ts = TS::define("TimeSource");
  rb_define_private_method(ts, "native_initialize", RUBY_METHOD_FUNC(ts_initialize), 3);
  rb_define_method(ts, "attach_node", RUBY_METHOD_FUNC(ts_attach_node), 1);
  rb_define_method(ts, "detach_node", RUBY_METHOD_FUNC(ts_detach_node), 0);
  rb_define_method(ts, "attach_clock", RUBY_METHOD_FUNC(ts_attach_clock), 1);
  rb_define_method(ts, "detach_clock", RUBY_METHOD_FUNC(ts_detach_clock), 1);
  rb_define_method(ts, "use_clock_thread?", RUBY_METHOD_FUNC(ts_use_clock_thread), 0);
  rb_define_method(ts, "use_clock_thread=", RUBY_METHOD_FUNC(ts_set_use_clock_thread), 1);
  rb_define_method(ts, "clock_thread_is_joinable?", RUBY_METHOD_FUNC(ts_clock_thread_is_joinable), 0);

  VALUE j = J::define("JumpHandler");
  rb_undef_alloc_func(j);
  rb_define_private_method(C::klass, "native_create_jump_callback",
                           RUBY_METHOD_FUNC(c_create_jump_callback), 5);
}

}  // namespace rbros2
