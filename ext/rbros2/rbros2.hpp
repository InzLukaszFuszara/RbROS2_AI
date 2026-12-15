// Shared helpers for the RbROS2 native extension.
#pragma once

#include <ruby.h>
#include <ruby/encoding.h>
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

// A Ruby non-local exit (exception, throw) raised inside a callback, carried
// across C++ frames as a C++ exception and resumed by guard().
struct RubyError
{
  int state;
};

// True while the current thread runs C++ code with the GVL released.
inline thread_local bool gvl_released = false;

// Runs f, converting C++ exceptions into RbROS2::Error. f must not call Ruby
// APIs that may raise (convert arguments before calling guard).
template<class F>
auto guard(F && f) -> decltype(f())
{
  std::string msg;
  int jump = 0;
  try {
    return f();
  } catch (const RubyError & e) {
    jump = e.state;
  } catch (const std::exception & e) {
    msg = e.what();
  } catch (...) {
    msg = "unknown C++ exception";
  }
  if (jump) {rb_jump_tag(jump);}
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
      bool previous = gvl_released;
      gvl_released = true;
      try {
        c->result = (*c->f)();
      } catch (...) {
        c->error = std::current_exception();
      }
      gvl_released = previous;
      return nullptr;
    }, &call, ubf, ubf_arg);
  if (call.error) {std::rethrow_exception(call.error);}
  return call.result;
}

// A Ruby Proc kept alive (GC-marked) for as long as C++ holds it.
class Callback
{
public:
  explicit Callback(VALUE proc);
  ~Callback();
  Callback(const Callback &) = delete;
  Callback & operator=(const Callback &) = delete;

  // Calls the proc with the argument built by make_arg (Qundef: no argument),
  // acquiring the GVL if needed. Ruby exceptions are rethrown as RubyError.
  template<class F>
  void operator()(F && make_arg) const
  {
    Invocation<F> call{proc_, &make_arg};
    run(&Invocation<F>::invoke, &call);
  }

private:
  template<class F>
  struct Invocation
  {
    VALUE proc;
    F * make_arg;
    static VALUE invoke(VALUE data)
    {
      auto * c = reinterpret_cast<Invocation *>(data);
      VALUE arg = (*c->make_arg)();
      return arg == Qundef ? rb_proc_call_with_block(c->proc, 0, nullptr, Qnil) :
             rb_proc_call_with_block(c->proc, 1, &arg, Qnil);
    }
  };

  void run(VALUE (* invoke)(VALUE), void * data) const;

  VALUE proc_;
};

using CallbackPtr = std::shared_ptr<Callback>;

inline CallbackPtr make_callback(VALUE proc) {return std::make_shared<Callback>(proc);}

// Maps Ruby symbols to C++ enum values.
template<class E>
struct EnumName
{
  const char * name;
  E value;
};

template<class E, size_t N>
E to_enum(const EnumName<E>(&names)[N], VALUE sym, const char * what)
{
  if (SYMBOL_P(sym)) {
    for (const auto & n : names) {
      if (rb_sym2id(sym) == rb_intern(n.name)) {return n.value;}
    }
  }
  rb_raise(rb_eArgError, "unknown %s: %" PRIsVALUE, what, rb_inspect(sym));
}

template<class E, size_t N>
VALUE to_sym(const EnumName<E>(&names)[N], E value)
{
  for (const auto & n : names) {
    if (n.value == value) {return ID2SYM(rb_intern(n.name));}
  }
  return Qnil;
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

inline std::chrono::nanoseconds to_nanoseconds(VALUE duration)
{
  return Wrap<rclcpp::Duration>::ref(duration).to_chrono<std::chrono::nanoseconds>();
}

void init_callback();
void init_context();
void init_message();
void init_qos();
void init_topics();
void init_timer();
void init_spin();
void init_node();
void init_logger();
void init_time();

}  // namespace rbros2
