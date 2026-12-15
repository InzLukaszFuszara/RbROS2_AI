// rclcpp::spin, rclcpp::spin_some and rclcpp::spin_all. Each runs a
// SingleThreadedExecutor exactly as rclcpp does, with the GVL released and
// the executor cancelled on Ruby interrupts (Ctrl-C, Thread#kill).
#include "rbros2.hpp"

namespace rbros2
{
namespace
{

using N = Wrap<rclcpp::Node>;

template<class F>
VALUE with_executor(VALUE node, F && op)
{
  auto n = N::ptr(node);
  guard([&] {
      rclcpp::executors::SingleThreadedExecutor executor;
      return without_gvl([&] {
               op(executor, n);
               return true;
             },
             [](void * e) {static_cast<rclcpp::Executor *>(e)->cancel();}, &executor);
    });
  return Qnil;
}

VALUE m_spin(VALUE, VALUE node)
{
  return with_executor(node, [](rclcpp::Executor & e, rclcpp::Node::SharedPtr n) {
             e.add_node(n);
             e.spin();
             e.remove_node(n);
           });
}

VALUE m_spin_some(VALUE, VALUE node)
{
  return with_executor(node, [](rclcpp::Executor & e, rclcpp::Node::SharedPtr n) {
             e.spin_node_some(n);
           });
}

VALUE m_spin_all(VALUE, VALUE node, VALUE max_duration)
{
  auto max = to_nanoseconds(max_duration);
  return with_executor(node, [max](rclcpp::Executor & e, rclcpp::Node::SharedPtr n) {
             e.spin_node_all(n, max);
           });
}

}  // namespace

void init_spin()
{
  rb_define_module_function(mRbROS2, "spin", RUBY_METHOD_FUNC(m_spin), 1);
  rb_define_module_function(mRbROS2, "spin_some", RUBY_METHOD_FUNC(m_spin_some), 1);
  rb_define_module_function(mRbROS2, "spin_all", RUBY_METHOD_FUNC(m_spin_all), 2);
}

}  // namespace rbros2
