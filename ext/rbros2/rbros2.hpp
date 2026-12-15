// Shared helpers for the RbROS2 native extension.
#pragma once

#include <ruby.h>
#include <ruby/thread.h>

#include <exception>
#include <memory>
#include <string>
#include <utility>
#include <vector>

#include <rclcpp/rclcpp.hpp>

namespace rbros2
{

extern VALUE mRbROS2;
extern VALUE eError;

// Holds a std::shared_ptr<T> inside a Ruby TypedData object.
template<class T>
struct Wrap
{
  static void dfree(void * p) {delete static_cast<std::shared_ptr<T> *>(p);}
  static size_t dsize(const void *) {return sizeof(std::shared_ptr<T>);}

  inline static VALUE klass = Qnil;
  inline static rb_data_type_t type = {
    "RbROS2", {nullptr, dfree, dsize, nullptr, {nullptr}}, nullptr, nullptr,
    RUBY_TYPED_FREE_IMMEDIATELY};

  static VALUE alloc(VALUE k)
  {
    return TypedData_Wrap_Struct(k, &type, new std::shared_ptr<T>());
  }

  static VALUE define(const char * name, VALUE under = mRbROS2)
  {
    klass = rb_define_class_under(under, name, rb_cObject);
    rb_define_alloc_func(klass, alloc);
    return klass;
  }

  static std::shared_ptr<T> & ptr(VALUE v)
  {
    return *static_cast<std::shared_ptr<T> *>(rb_check_typeddata(v, &type));
  }

  static T & ref(VALUE v)
  {
    auto & p = ptr(v);
    if (!p) {rb_raise(eError, "uninitialized %s", rb_obj_classname(v));}
    return *p;
  }

  static VALUE wrap(std::shared_ptr<T> p)
  {
    VALUE v = alloc(klass);
    ptr(v) = std::move(p);
    return v;
  }

  static VALUE wrap(const T & value) {return wrap(std::make_shared<T>(value));}
};

// Runs f, converting C++ exceptions into RbROS2::Error. f must not call Ruby
// APIs that may raise (convert arguments before calling guard).
template<class F>
auto guard(F && f) -> decltype(f())
{
  std::string msg;
  try {
    return f();
  } catch (const std::exception & e) {
    msg = e.what();
  } catch (...) {
    msg = "unknown C++ exception";
  }
  rb_raise(eError, "%s", msg.c_str());
}

// Runs f without the GVL; ubf interrupts it (e.g. on Thread#raise / Ctrl-C).
template<class F>
auto without_gvl(F && f, rb_unblock_function_t * ubf, void * ubf_arg) -> decltype(f())
{
  using R = decltype(f());
  struct Call
  {
    F * f;
    R result{};
    std::exception_ptr error;
  } call{&f, {}, {}};
  rb_thread_call_without_gvl(
    [](void * data) -> void * {
      auto * c = static_cast<Call *>(data);
      try {
        c->result = (*c->f)();
      } catch (...) {
        c->error = std::current_exception();
      }
      return nullptr;
    }, &call, ubf, ubf_arg);
  if (call.error) {std::rethrow_exception(call.error);}
  return call.result;
}

inline std::string to_str(VALUE v) {return std::string(StringValuePtr(v), RSTRING_LEN(v));}
inline VALUE to_rb(const std::string & s) {return rb_utf8_str_new(s.data(), s.size());}
inline VALUE to_rb(bool b) {return b ? Qtrue : Qfalse;}

std::vector<std::string> to_strings(VALUE array);
VALUE to_rb(const std::vector<std::string> & strings);
std::vector<const char *> to_argv(const std::vector<std::string> & args);

rcl_clock_type_t to_clock_type(VALUE sym);
VALUE to_rb(rcl_clock_type_t type);

// nil -> global default context
rclcpp::Context::SharedPtr to_context(VALUE v);

void init_context();
void init_node();
void init_logger();
void init_time();

}  // namespace rbros2
