// rclcpp::Logger bindings and RCLCPP_<LEVEL> logging macros.
#include "rbros2.hpp"

namespace rbros2
{
namespace
{

using L = Wrap<rclcpp::Logger>;
using Level = rclcpp::Logger::Level;

const std::pair<const char *, Level> kLevels[] = {
  {"unset", Level::Unset}, {"debug", Level::Debug}, {"info", Level::Info},
  {"warn", Level::Warn}, {"error", Level::Error}, {"fatal", Level::Fatal},
};

VALUE m_get_logger(VALUE, VALUE name)
{
  auto n = to_str(name);
  return L::wrap(guard([&] {return rclcpp::get_logger(n);}));
}

VALUE m_logging_directory(VALUE)
{
  return to_rb(guard([] {return rclcpp::get_logging_directory().string();}));
}

VALUE l_name(VALUE self)
{
  const char * name = L::ref(self).get_name();
  return name ? rb_utf8_str_new_cstr(name) : Qnil;
}

VALUE l_get_child(VALUE self, VALUE suffix)
{
  auto & l = L::ref(self);
  auto s = to_str(suffix);
  return L::wrap(guard([&] {return l.get_child(s);}));
}

VALUE l_set_level(VALUE self, VALUE level)
{
  auto & l = L::ref(self);
  for (const auto & [name, value] : kLevels) {
    if (rb_sym2id(level) == rb_intern(name)) {
      guard([&] {l.set_level(value);});
      return level;
    }
  }
  rb_raise(rb_eArgError, "unknown logger level: %" PRIsVALUE, level);
}

VALUE l_effective_level(VALUE self)
{
  auto & l = L::ref(self);
  auto level = guard([&] {return l.get_effective_level();});
  for (const auto & [name, value] : kLevels) {
    if (value == level) {return ID2SYM(rb_intern(name));}
  }
  return Qnil;
}

#define RBROS2_LOG(LEVEL, method) \
  VALUE method(VALUE self, VALUE message) \
  { \
    const auto & l = L::ref(self); \
    auto msg = to_str(rb_String(message)); \
    RCLCPP_ ## LEVEL(l, "%s", msg.c_str()); \
    return Qnil; \
  }

RBROS2_LOG(DEBUG, l_debug)
RBROS2_LOG(INFO, l_info)
RBROS2_LOG(WARN, l_warn)
RBROS2_LOG(ERROR, l_error)
RBROS2_LOG(FATAL, l_fatal)

}  // namespace

void init_logger()
{
  rb_define_module_function(mRbROS2, "get_logger", RUBY_METHOD_FUNC(m_get_logger), 1);
  rb_define_module_function(mRbROS2, "logging_directory", RUBY_METHOD_FUNC(m_logging_directory), 0);

  VALUE l = L::define("Logger");
  rb_undef_alloc_func(l);
  rb_define_method(l, "name", RUBY_METHOD_FUNC(l_name), 0);
  rb_define_method(l, "get_child", RUBY_METHOD_FUNC(l_get_child), 1);
  rb_define_method(l, "level=", RUBY_METHOD_FUNC(l_set_level), 1);
  rb_define_method(l, "effective_level", RUBY_METHOD_FUNC(l_effective_level), 0);
  rb_define_method(l, "debug", RUBY_METHOD_FUNC(l_debug), 1);
  rb_define_method(l, "info", RUBY_METHOD_FUNC(l_info), 1);
  rb_define_method(l, "warn", RUBY_METHOD_FUNC(l_warn), 1);
  rb_define_method(l, "error", RUBY_METHOD_FUNC(l_error), 1);
  rb_define_method(l, "fatal", RUBY_METHOD_FUNC(l_fatal), 1);
}

}  // namespace rbros2
