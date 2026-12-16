// Entry point: rclcpp/utilities.hpp bindings and shared conversions.
#include "rbros2.hpp"

namespace rbros2
{

VALUE mRbROS2 = Qnil;
VALUE eError = Qnil;

std::vector<std::string> to_strings(VALUE array)
{
  array = rb_Array(array);
  std::vector<std::string> out;
  for (long i = 0; i < RARRAY_LEN(array); ++i) {
    out.push_back(to_str(rb_String(rb_ary_entry(array, i))));
  }
  return out;
}

VALUE to_rb(const std::vector<std::string> & strings)
{
  VALUE out = rb_ary_new_capa(static_cast<long>(strings.size()));
  for (const auto & s : strings) {rb_ary_push(out, to_rb(s));}
  return out;
}

std::vector<const char *> to_argv(const std::vector<std::string> & args)
{
  std::vector<const char *> argv;
  for (const auto & a : args) {argv.push_back(a.c_str());}
  return argv;
}

rcl_clock_type_t to_clock_type(VALUE sym)
{
  ID id = rb_sym2id(sym);
  if (id == rb_intern("ros_time")) {return RCL_ROS_TIME;}
  if (id == rb_intern("system_time")) {return RCL_SYSTEM_TIME;}
  if (id == rb_intern("steady_time")) {return RCL_STEADY_TIME;}
  rb_raise(rb_eArgError, "unknown clock type: %" PRIsVALUE, sym);
}

VALUE to_rb(rcl_clock_type_t type)
{
  switch (type) {
    case RCL_ROS_TIME: return ID2SYM(rb_intern("ros_time"));
    case RCL_SYSTEM_TIME: return ID2SYM(rb_intern("system_time"));
    case RCL_STEADY_TIME: return ID2SYM(rb_intern("steady_time"));
    default: return ID2SYM(rb_intern("uninitialized"));
  }
}

rclcpp::Context::SharedPtr to_context(VALUE v)
{
  if (NIL_P(v)) {return rclcpp::contexts::get_global_default_context();}
  return Wrap<rclcpp::Context>::ptr(v);
}

namespace
{

const std::pair<const char *, rclcpp::SignalHandlerOptions> kSignalOptions[] = {
  {"all", rclcpp::SignalHandlerOptions::All},
  {"sigint", rclcpp::SignalHandlerOptions::SigInt},
  {"sigterm", rclcpp::SignalHandlerOptions::SigTerm},
  {"none", rclcpp::SignalHandlerOptions::None},
};

rclcpp::SignalHandlerOptions to_signal_options(VALUE sym)
{
  for (const auto & [name, opt] : kSignalOptions) {
    if (rb_sym2id(sym) == rb_intern(name)) {return opt;}
  }
  rb_raise(rb_eArgError, "unknown signal handler options: %" PRIsVALUE, sym);
}

VALUE m_init(VALUE, VALUE argv, VALUE init_options, VALUE signal_options)
{
  auto args = to_strings(argv);
  auto opts = NIL_P(init_options) ? rclcpp::InitOptions() :
    Wrap<rclcpp::InitOptions>::ref(init_options);
  auto sig = to_signal_options(signal_options);
  guard([&] {
      auto cargv = to_argv(args);
      rclcpp::init(static_cast<int>(cargv.size()), cargv.data(), opts, sig);
    });
  return Qnil;
}

VALUE m_init_and_remove_ros_arguments(VALUE, VALUE argv, VALUE init_options)
{
  auto args = to_strings(argv);
  auto opts = NIL_P(init_options) ? rclcpp::InitOptions() :
    Wrap<rclcpp::InitOptions>::ref(init_options);
  return to_rb(guard([&] {
      auto cargv = to_argv(args);
      return rclcpp::init_and_remove_ros_arguments(
        static_cast<int>(cargv.size()), cargv.data(), opts);
    }));
}

VALUE m_remove_ros_arguments(VALUE, VALUE argv)
{
  auto args = to_strings(argv);
  return to_rb(guard([&] {
      auto cargv = to_argv(args);
      return rclcpp::remove_ros_arguments(static_cast<int>(cargv.size()), cargv.data());
    }));
}

VALUE m_shutdown(VALUE, VALUE context, VALUE reason)
{
  auto ctx = NIL_P(context) ? nullptr : Wrap<rclcpp::Context>::ptr(context);
  auto why = to_str(reason);
  return to_rb(guard([&] {return release_gvl([&] {return rclcpp::shutdown(ctx, why);});}));
}

VALUE m_ok(VALUE, VALUE context)
{
  auto ctx = NIL_P(context) ? nullptr : Wrap<rclcpp::Context>::ptr(context);
  return to_rb(guard([&] {return rclcpp::ok(ctx);}));
}

VALUE m_sleep_for(VALUE, VALUE duration, VALUE context)
{
  auto ns = Wrap<rclcpp::Duration>::ref(duration).to_chrono<std::chrono::nanoseconds>();
  auto ctx = to_context(context);
  return to_rb(guard([&] {
      return without_gvl([&] {return rclcpp::sleep_for(ns, ctx);},
      [](void * c) {static_cast<rclcpp::Context *>(c)->interrupt_all_sleep_for();},
      ctx.get());
    }));
}

VALUE m_install_signal_handlers(VALUE, VALUE options)
{
  auto opt = to_signal_options(options);
  return to_rb(guard([&] {return rclcpp::install_signal_handlers(opt);}));
}

VALUE m_uninstall_signal_handlers(VALUE)
{
  return to_rb(guard([] {return rclcpp::uninstall_signal_handlers();}));
}

VALUE m_signal_handlers_installed(VALUE)
{
  return to_rb(rclcpp::signal_handlers_installed());
}

VALUE m_current_signal_handler_options(VALUE)
{
  auto current = rclcpp::get_current_signal_handler_options();
  for (const auto & [name, opt] : kSignalOptions) {
    if (opt == current) {return ID2SYM(rb_intern(name));}
  }
  return Qnil;
}

VALUE m_expand_topic_or_service_name(VALUE, VALUE name, VALUE node_name, VALUE ns, VALUE service)
{
  auto n = to_str(name);
  auto node = to_str(node_name);
  auto space = to_str(ns);
  auto is_service = RTEST(service);
  return to_rb(guard([&] {
      return rclcpp::expand_topic_or_service_name(n, node, space, is_service);
    }));
}

}  // namespace
}  // namespace rbros2

extern "C" void Init_rbros2()
{
  using namespace rbros2;
  mRbROS2 = rb_define_module("RbROS2");
  eError = rb_define_class_under(mRbROS2, "Error", rb_eStandardError);

#define fn(name, func, argc) \
  rb_define_module_function(mRbROS2, name, RUBY_METHOD_FUNC(func), argc)
  fn("native_init", m_init, 3);
  fn("native_init_and_remove_ros_arguments", m_init_and_remove_ros_arguments, 2);
  fn("remove_ros_arguments", m_remove_ros_arguments, 1);
  fn("native_shutdown", m_shutdown, 2);
  fn("native_ok", m_ok, 1);
  fn("native_sleep_for", m_sleep_for, 2);
  fn("native_install_signal_handlers", m_install_signal_handlers, 1);
  fn("uninstall_signal_handlers", m_uninstall_signal_handlers, 0);
  fn("signal_handlers_installed?", m_signal_handlers_installed, 0);
  fn("current_signal_handler_options", m_current_signal_handler_options, 0);
  fn("native_expand_topic_or_service_name", m_expand_topic_or_service_name, 4);

  init_exceptions();
  init_callback();
  init_time();
  init_context();
  init_qos();
  init_node();
  init_node_interfaces();
  init_executor();
  init_graph();
  init_logger();
  init_message();
  init_topics();
  init_timer();
  init_spin();
  init_service();
  init_parameters();
  init_lowlevel();
  init_time_source();
  init_type_descriptions();
  init_action();
  init_lifecycle();
  init_components();
}
