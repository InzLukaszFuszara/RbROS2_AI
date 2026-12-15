// rclcpp::Logger bindings and RCLCPP_<LEVEL> logging macros.
#include "rbros2.hpp"

#include <cstdio>
#include <unordered_map>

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

// State of one call site of a conditional logging method; in C++ the
// RCUTILS_LOG_CONDITION_* macros keep it in static variables of each macro
// expansion, in Ruby each caller location (file:line) has its own.
struct LogSite
{
  bool once_logged = false;
  bool first = true;
  bool throttle_initialized = false;
  rcutils_duration_value_t duration = 0;
  rcutils_time_point_value_t last_logged = 0;
};

std::unordered_map<std::string, LogSite> & log_sites()
{
  static std::unordered_map<std::string, LogSite> sites;  // guarded by the GVL
  return sites;
}

void log(const rclcpp::Logger & l, Level level, const std::string & msg)
{
  switch (level) {
    case Level::Debug: RCLCPP_DEBUG(l, "%s", msg.c_str()); break;
    case Level::Info: RCLCPP_INFO(l, "%s", msg.c_str()); break;
    case Level::Warn: RCLCPP_WARN(l, "%s", msg.c_str()); break;
    case Level::Error: RCLCPP_ERROR(l, "%s", msg.c_str()); break;
    case Level::Fatal: RCLCPP_FATAL(l, "%s", msg.c_str()); break;
    default: break;
  }
}

// RCUTILS_LOG_CONDITION_THROTTLE_BEFORE with the time point of
// RCLCPP_<LEVEL>_THROTTLE (clock.now()).
bool throttle(LogSite & site, rclcpp::Clock & clock, int64_t duration_ms)
{
  if (!site.throttle_initialized) {
    site.throttle_initialized = true;
    site.duration = RCUTILS_MS_TO_NS(static_cast<rcutils_duration_value_t>(duration_ms));
  }
  rcutils_time_point_value_t now = 0;
  bool condition = true;
  try {
    now = clock.now().nanoseconds();
    condition = now >= site.last_logged + site.duration;
  } catch (...) {
    RCUTILS_SAFE_FWRITE_TO_STDERR(
      "[rclcpp|logging.hpp] RCLCPP_THROTTLE could not get current time stamp\n");
    RCLCPP_ERROR(rclcpp::get_logger(""), "getting current steady time failed");
  }
  if (condition) {site.last_logged = now;}
  return condition;
}

// RCLCPP_<LEVEL>_ONCE / _EXPRESSION / _FUNCTION / _SKIPFIRST / _THROTTLE /
// _SKIPFIRST_THROTTLE: the condition is evaluated only when the level is
// enabled, as in RCUTILS_LOG_COND_NAMED.
VALUE l_log_conditional(
  VALUE self, VALUE level, VALUE kind, VALUE site_key, VALUE arg, VALUE duration, VALUE message)
{
  const auto & l = L::ref(self);
  Level severity = Level::Unset;
  for (const auto & [name, value] : kLevels) {
    if (SYMBOL_P(level) && rb_sym2id(level) == rb_intern(name)) {severity = value;}
  }
  if (severity == Level::Unset) {rb_raise(rb_eArgError, "unknown logger level: %" PRIsVALUE, level);}
  VALUE text = rb_String(message);
  if (static_cast<int>(severity) < static_cast<int>(guard([&] {return l.get_effective_level();}))) {
    return Qfalse;
  }
  ID k = rb_sym2id(kind);
  bool condition = true;
  if (k == rb_intern("expression")) {
    condition = RTEST(arg);
  } else if (k == rb_intern("function")) {
    condition = RTEST(rb_funcall(arg, rb_intern("call"), 0));
  } else {
    bool throttled = k == rb_intern("throttle") || k == rb_intern("skipfirst_throttle");
    rclcpp::Clock * clock = throttled ? &Wrap<rclcpp::Clock>::ref(arg) : nullptr;
    int64_t duration_ms = throttled ? NUM2LL(duration) : 0;
    auto & site = log_sites()[to_str(site_key)];
    if (throttled) {condition = throttle(site, *clock, duration_ms);}
    if (condition && k == rb_intern("once")) {
      condition = !site.once_logged;
      site.once_logged = true;
    } else if (condition && (k == rb_intern("skipfirst") || k == rb_intern("skipfirst_throttle"))) {
      condition = !site.first;
      site.first = false;
    }
  }
  if (condition) {log(l, severity, to_str(text));}
  return to_rb(condition);
}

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
  rb_define_private_method(l, "native_log_conditional", RUBY_METHOD_FUNC(l_log_conditional), 6);
}

}  // namespace rbros2
