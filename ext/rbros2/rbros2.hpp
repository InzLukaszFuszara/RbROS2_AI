// Shared helpers for the RbROS2 native extension.
#pragma once

#include <ruby.h>
#include <ruby/encoding.h>
#include <ruby/thread.h>

#ifdef _WIN32
// On mswin ruby.h includes <windows.h>, whose ERROR macro (wingdi.h) breaks
// rclcpp_lifecycle's CallbackReturn::ERROR.
#undef ERROR
#endif

#include <exception>
#include <functional>
#include <future>
#include <memory>
#include <string>
#include <utility>
#include <vector>

#include <rclcpp/rclcpp.hpp>
#include <rclcpp/serialization.hpp>
#include <rclcpp_lifecycle/lifecycle_node.hpp>
#include <rosidl_typesupport_introspection_cpp/message_introspection.hpp>

namespace rbros2
{

extern VALUE mRbROS2;
extern VALUE eError;
// RbROS2::NodeMethods: bindings shared by RbROS2::Node and
// RbROS2::Lifecycle::LifecycleNode (node.cpp).
extern VALUE mNodeMethods;
// RbROS2::Lifecycle (lifecycle.cpp).
extern VALUE mLifecycle;

// True while the current thread runs a TypedData free function. Destructors
// run there (e.g. ~Node calling time jump callbacks) must not call Ruby: when
// Ruby exits, objects are freed outside the GC (rb_during_gc() is false) and
// the procs may already be gone.
inline thread_local bool freeing = false;

// Marks the current thread as freeing Ruby objects for its lifetime.
class FreeScope
{
public:
  FreeScope()
  : previous_(freeing) {freeing = true;}
  ~FreeScope() {freeing = previous_;}
  FreeScope(const FreeScope &) = delete;
  FreeScope & operator=(const FreeScope &) = delete;

private:
  bool previous_;
};

// Holds a std::shared_ptr<T> inside a Ruby TypedData object.
template<class T>
struct Wrap
{
  static void dfree(void * p)
  {
    FreeScope scope;
    delete static_cast<std::shared_ptr<T> *>(p);
  }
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

// Thrown when a GVL-free wait ended because of a pending Ruby interrupt
// (Ctrl-C, Thread#raise/kill); guard() then lets Ruby handle the interrupt.
struct Interrupted {};

// True while the current thread runs C++ code with the GVL released.
inline thread_local bool gvl_released = false;

// Data of a C++ exception, taken while it is being handled; the Ruby
// exception is built after the C++ handler has finished (exceptions.cpp).
struct ErrorInfo
{
  VALUE klass = Qnil;
  std::string what;
  // RCLErrorBase fields (rcl == true).
  bool rcl = false;
  int64_t ret = 0;
  std::string rcl_message;
  std::string file;
  size_t line = 0;
  std::string formatted_message;
  // NameValidationError fields (name_validation == true).
  bool name_validation = false;
  std::string name_type;
  std::string name;
  std::string error_msg;
  size_t invalid_index = 0;
  // UnknownROSArgsError::unknown_ros_args.
  std::vector<std::string> unknown_ros_args;
};

// Describes the exception currently being handled (call inside catch).
ErrorInfo describe_current_exception();

// Builds the RbROS2 exception matching the C++ exception type.
VALUE make_error(const ErrorInfo & info);

// Runs f, converting C++ exceptions into RbROS2::Error subclasses mirroring
// rclcpp::exceptions. f must not call Ruby APIs that may raise (convert
// arguments before calling guard).
template<class F>
auto guard(F && f) -> decltype(f())
{
  using R = decltype(f());
  int jump = 0;
  bool interrupted = false;
  VALUE exception = Qnil;
  {
    // Scoped so that no C++ object is alive when Ruby raises (longjmp).
    ErrorInfo error;
    try {
      return f();
    } catch (const RubyError & e) {
      jump = e.state;
    } catch (const Interrupted &) {
      interrupted = true;
    } catch (...) {
      error = describe_current_exception();
    }
    if (!jump && !interrupted) {exception = make_error(error);}
  }
  if (jump) {rb_jump_tag(jump);}
  if (interrupted) {
    rb_thread_check_ints();
    if constexpr (std::is_void_v<R>) {
      return;
    } else if constexpr (std::is_default_constructible_v<R>) {
      return R{};
    } else {
      rb_raise(eError, "interrupted");
    }
  }
  rb_exc_raise(exception);
}

// Runs f without the GVL; ubf interrupts it (e.g. on Thread#raise / Ctrl-C).
// Throws Interrupted if a Ruby interrupt is pending afterwards. Use in guard().
template<class F>
auto without_gvl(F && f, rb_unblock_function_t * ubf, void * ubf_arg) -> decltype(f())
{
  using R = decltype(f());
  struct Call
  {
    F * f;
    R result{};
    std::exception_ptr error;
    bool started = false;
  } call{&f, {}, {}, false};
  for (;;) {
    rb_thread_call_without_gvl2(
      [](void * data) -> void * {
        auto * c = static_cast<Call *>(data);
        c->started = true;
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
    if (call.started) {break;}
    // Ruby skips the call when any interrupt flag is set, including the
    // timer (time slice) and postponed-job flags, which the Windows timer
    // thread sets every 100 ms. Without a real interrupt (Thread#raise,
    // signal), handle those flags and try again.
    if (rb_thread_interrupted(rb_thread_current())) {throw Interrupted{};}
    rb_thread_check_ints();
  }
  if (call.error) {std::rethrow_exception(call.error);}
  if (rb_thread_interrupted(rb_thread_current())) {throw Interrupted{};}
  return call.result;
}

// Runs f without the GVL for a short call that may wait for Ruby callbacks
// run by other Ruby threads (e.g. Context::shutdown waiting for the rclcpp
// signal handler thread, which waits for a Ruby worker running on_shutdown
// callbacks). rb_thread_call_without_gvl2 skips f when an interrupt is
// pending: f then runs with the GVL held. Use in guard().
template<class F>
auto release_gvl(F && f) -> decltype(f())
{
  using R = decltype(f());
  struct Call
  {
    F * f;
    R result{};
    bool ran = false;
    std::exception_ptr error;
  } call{&f, {}, false, {}};
  rb_thread_call_without_gvl2(
    [](void * data) -> void * {
      auto * c = static_cast<Call *>(data);
      c->ran = true;
      bool previous = gvl_released;
      gvl_released = true;
      try {
        c->result = (*c->f)();
      } catch (...) {
        c->error = std::current_exception();
      }
      gvl_released = previous;
      return nullptr;
    }, &call, [](void *) {}, nullptr);
  if (call.error) {std::rethrow_exception(call.error);}
  return call.ran ? call.result : f();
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
    (*this)(make_arg, [](VALUE) {});
  }

  // As above; on_result receives the proc's return value (with the GVL held,
  // inside the protected region, so it may raise).
  template<class F, class G>
  void operator()(F && make_arg, G && on_result) const
  {
    using I = Invocation<std::remove_reference_t<F>, std::remove_reference_t<G>>;
    I call{proc_, &make_arg, &on_result};
    run(&I::invoke, &call);
  }

private:
  template<class F, class G>
  struct Invocation
  {
    VALUE proc;
    F * make_arg;
    G * on_result;
    static VALUE invoke(VALUE data)
    {
      auto * c = reinterpret_cast<Invocation *>(data);
      VALUE arg = (*c->make_arg)();
      VALUE result = arg == Qundef ? rb_proc_call_with_block(c->proc, 0, nullptr, Qnil) :
        rb_proc_call_with_block(c->proc, 1, &arg, Qnil);
      (*c->on_result)(result);
      return Qnil;
    }
  };

  void run(VALUE (* invoke)(VALUE), void * data) const;

  VALUE proc_;

public:
  VALUE proc() const {return proc_;}
};

using CallbackPtr = std::shared_ptr<Callback>;

inline CallbackPtr make_callback(VALUE proc) {return std::make_shared<Callback>(proc);}

// std::function target calling a Ruby proc without arguments; lets bindings
// find the proc behind a std::function<void()> returned by rclcpp.
struct RubyFunction
{
  CallbackPtr callback;
  void operator()() const {(*callback)([] {return Qundef;});}
};

// Marks an executor as spinning in this thread for its lifetime. Errors of
// callbacks run on rclcpp threads (or deferred, see defer_errors) cancel all
// spinning executors and are re-raised by raise_callback_error().
class SpinScope
{
public:
  // defer_errors: callbacks on this thread record errors instead of
  // unwinding (needed where rclcpp joins its own threads, e.g.
  // MultiThreadedExecutor::spin).
  explicit SpinScope(rclcpp::Executor * executor, bool defer_errors = false);
  ~SpinScope();
  SpinScope(const SpinScope &) = delete;
  SpinScope & operator=(const SpinScope &) = delete;

private:
  rclcpp::Executor * executor_;
  bool previous_defer_;
};

// Raises the error recorded by a callback run outside a Ruby frame, if any.
void raise_callback_error();

// Queues fn for the dispatcher thread (GVL held) and returns at once; used
// for rmw listener callbacks, which must not block. Errors are recorded as
// for other callbacks run outside a Ruby frame.
void post_to_ruby(std::function<void()> fn);

// rmw-style callback (size_t count) running the proc asynchronously.
inline std::function<void(size_t)> async_count_callback(VALUE proc)
{
  auto cb = make_callback(proc);
  return [cb](size_t count) {
           post_to_ruby([cb, count] {(*cb)([count] {return SIZET2NUM(count);});});
         };
}

// Spins op(executor) without the GVL, cancelling the executor on Ruby
// interrupts; re-raises recorded callback errors.
template<class F>
void spin_executor(const std::shared_ptr<rclcpp::Executor> & executor, F && op, bool defer = false)
{
  guard([&] {
      SpinScope scope(executor.get(), defer);
      without_gvl([&] {
          op(*executor);
          return true;
        },
        [](void * e) {static_cast<rclcpp::Executor *>(e)->cancel();}, executor.get());
    });
  raise_callback_error();
}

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

inline std::string to_str(VALUE v)
{
  // The type has to be checked before the length is read, and C++ does not
  // promise the order in which arguments are evaluated.
  StringValue(v);
  return std::string(RSTRING_PTR(v), RSTRING_LEN(v));
}
inline VALUE to_rb(const std::string & s) {return rb_utf8_str_new(s.data(), static_cast<long>(s.size()));}
inline VALUE to_rb(bool b) {return b ? Qtrue : Qfalse;}

// Key of a native object in an ObjectSpace::WeakMap, which compares keys by
// identity: a Float, stored as an immediate (flonum) by 64-bit Ruby. An
// Integer address would be a heap Bignum on Windows, where long (and so a
// Fixnum) has 32 bits, and lookups with a new Bignum would find nothing.
inline VALUE address_key(const void * p)
{
  return p ? DBL2NUM(static_cast<double>(reinterpret_cast<uintptr_t>(p))) : Qnil;
}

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

// Message type support (message.cpp).
using MessageMembers = rosidl_typesupport_introspection_cpp::MessageMembers;

struct MessageType
{
  std::string name;
  std::shared_ptr<rcpputils::SharedLibrary> cpp_library;
  std::shared_ptr<rcpputils::SharedLibrary> introspection_library;
  const rosidl_message_type_support_t * type_support{};
  const MessageMembers * members{};
  std::unique_ptr<rclcpp::SerializationBase> serialization;
};

// rclcpp::get_typesupport_library, loaded once and kept for the process
// lifetime (message.cpp).
std::shared_ptr<rcpputils::SharedLibrary> typesupport_library(
  const std::string & type, const std::string & typesupport_identifier);
// Allocates an initialized message owned by a hidden Ruby object (GC frees it).
VALUE new_message_buffer(const MessageMembers * members, void ** data);
// Allocates an initialized message owned by C++.
std::shared_ptr<void> make_message(const MessageMembers * members);
VALUE message_to_hash(const MessageMembers * members, const void * message);
void message_from_hash(const MessageMembers * members, void * message, VALUE hash);
// Introspection members of a message type such as "rcl_interfaces/msg/Parameter"
// (loaded once, kept for the process lifetime).
const MessageMembers * message_members(const std::string & type);

// Converts a C++ message struct of the given ROS type to/from a Ruby Hash.
template<class T>
VALUE struct_to_hash(const char * type, const T & message)
{
  return message_to_hash(message_members(type), &message);
}

template<class T>
T struct_from_hash(const char * type, VALUE hash)
{
  T message;
  message_from_hash(message_members(type), &message, hash);
  return message;
}

// Result of an asynchronous operation (std::shared_future of any type).
struct FutureHandle
{
  virtual ~FutureHandle() = default;
  // Blocking wait, safe without the GVL.
  virtual std::future_status wait_for(std::chrono::nanoseconds timeout) const = 0;
  virtual bool valid() const = 0;
  // Converts the ready value to Ruby (GVL held; may throw the stored exception).
  virtual VALUE value() const = 0;
  int64_t request_id = -1;
  // Destroyed after the derived future: keeps alive the object that the
  // future's value needs on destruction (rclcpp::GenericClient responses).
  std::shared_ptr<void> keep_alive;
};

template<class T>
struct TypedFuture : FutureHandle
{
  TypedFuture(std::shared_future<T> f, std::function<VALUE(const T &)> c)
  : future(std::move(f)), convert(std::move(c)) {}

  std::future_status wait_for(std::chrono::nanoseconds timeout) const override
  {
    return future.wait_for(timeout);
  }
  bool valid() const override {return future.valid();}
  VALUE value() const override {return convert(future.get());}

  std::shared_future<T> future;
  std::function<VALUE(const T &)> convert;
};

// Wraps a future as RbROS2::Future (service.cpp).
VALUE wrap_future(std::shared_ptr<FutureHandle> future);

// Adapts FutureHandle to the FutureT interface of spin_until_future_complete.
struct FutureRef
{
  std::shared_ptr<FutureHandle> handle;
  template<class Rep, class Period>
  std::future_status wait_for(const std::chrono::duration<Rep, Period> & timeout) const
  {
    return handle->wait_for(std::chrono::duration_cast<std::chrono::nanoseconds>(timeout));
  }
};

FutureRef to_future_ref(VALUE future);
VALUE to_rb(rclcpp::FutureReturnCode code);

// Clients and services of both RbROS2 kinds (service.cpp).
rclcpp::ClientBase::SharedPtr to_client_base(VALUE client);
rclcpp::ServiceBase::SharedPtr to_service_base(VALUE service);
// rmw_request_id_t <-> [writer_guid, sequence_number] (RbROS2::RequestId#to_a).
VALUE header_to_rb(const rmw_request_id_t & header);
rmw_request_id_t header_from_rb(VALUE header);

// SerializedMessage and MessageInfo (lowlevel.cpp).
VALUE to_rb(const rclcpp::SerializedMessage & message);
VALUE to_rb(const rclcpp::MessageInfo & info);
VALUE bytes_to_rb(const rclcpp::SerializedMessage & message);
rclcpp::SerializedMessage to_serialized_message(VALUE bytes_or_message);

// nil -> nullptr (default callback group).
rclcpp::CallbackGroup::SharedPtr to_callback_group(VALUE group);
rclcpp::CallbackGroupType to_callback_group_type(VALUE type);

// RbROS2::Waitable or an action server / client (lowlevel.cpp).
rclcpp::Waitable::SharedPtr to_waitable(VALUE waitable);
// Action server / client behind a Ruby object, or nullptr (action_*.cpp).
rclcpp::Waitable::SharedPtr action_server_waitable(VALUE object);
rclcpp::Waitable::SharedPtr action_client_waitable(VALUE object);

// Calls f with the shared pointer to the C++ node of a Ruby Node
// (rclcpp::Node) or Lifecycle::LifecycleNode (rclcpp_lifecycle::LifecycleNode);
// both C++ classes have the same node API, so the bindings are generic.
template<class F>
decltype(auto) with_node(VALUE node, F && f)
{
  using LN = rclcpp_lifecycle::LifecycleNode;
  if (rb_typeddata_is_kind_of(node, &Wrap<LN>::type)) {
    Wrap<LN>::ref(node);  // raises if uninitialized
    return f(Wrap<LN>::ptr(node));
  }
  Wrap<rclcpp::Node>::ref(node);
  return f(Wrap<rclcpp::Node>::ptr(node));
}

// NodeBaseInterface of a Ruby Node, LifecycleNode or NodeBaseInterface (the
// overloads of rclcpp taking node interfaces).
inline rclcpp::node_interfaces::NodeBaseInterface::SharedPtr node_base_interface(VALUE node)
{
  using Base = Wrap<rclcpp::node_interfaces::NodeBaseInterface>;
  if (rb_typeddata_is_kind_of(node, &Base::type)) {
    Base::ref(node);  // raises if uninitialized
    return Base::ptr(node);
  }
  return with_node(node, [](const auto & n) {return n->get_node_base_interface();});
}

// QoS of a publisher after parameter overrides (qos_overriding_options),
// as rclcpp::create_publisher computes it (topics.cpp).
rclcpp::QoS publisher_qos(
  rclcpp::node_interfaces::NodeParametersInterface::SharedPtr parameters,
  rclcpp::node_interfaces::NodeTopicsInterface::SharedPtr topics,
  const std::string & topic, const rclcpp::QoS & qos, const rclcpp::PublisherOptions & options);

// Node interfaces (node_interfaces.cpp): the interface of a Ruby Node or
// RbROS2::Node*Interface object (shared bindings of both classes).
rclcpp::node_interfaces::NodeGraphInterface & graph_interface(VALUE self);
rclcpp::node_interfaces::NodeParametersInterface & parameters_interface(VALUE self);

// Parameters (parameters.cpp).
rclcpp::ParameterValue to_parameter_value(VALUE value, VALUE type = Qnil);
VALUE parameter_value_to_rb(const rclcpp::ParameterValue & value);
std::vector<rclcpp::Parameter> to_parameters(VALUE array);
VALUE parameters_to_rb(const std::vector<rclcpp::Parameter> & parameters);

void init_exceptions();
void init_callback();
void init_context();
void init_message();
void init_qos();
void init_topics();
void init_timer();
void init_spin();
void init_service();
void init_parameters();
void init_executor();
void init_graph();
void init_lowlevel();
void init_time_source();
void init_type_descriptions();
void init_node_interfaces();
void init_node();
void init_logger();
void init_time();
void init_action();
void init_lifecycle();
void init_components();

}  // namespace rbros2
