// Parameters: rclcpp::ParameterValue, rclcpp::Parameter, Node parameter API
// and callbacks, NodeOptions parameter overrides, Async/SyncParametersClient,
// ParameterEventHandler, ParameterEventsFilter, ParameterService and
// parameter maps (YAML).
#include "rbros2.hpp"

#include <atomic>
#include <optional>
#include <sstream>

#include <rclcpp/parameter_events_filter.hpp>
#include <rclcpp/parameter_map.hpp>
#include <rclcpp/parameter_service.hpp>

namespace rbros2
{
namespace
{

namespace msg = rcl_interfaces::msg;
using PV = Wrap<rclcpp::ParameterValue>;
using P = Wrap<rclcpp::Parameter>;
using N = Wrap<rclcpp::Node>;
using NO = Wrap<rclcpp::NodeOptions>;
using Q = Wrap<rclcpp::QoS>;
using PreHandle = Wrap<rclcpp::node_interfaces::PreSetParametersCallbackHandle>;
using OnHandle = Wrap<rclcpp::node_interfaces::OnSetParametersCallbackHandle>;
using PostHandle = Wrap<rclcpp::node_interfaces::PostSetParametersCallbackHandle>;
using APC = Wrap<rclcpp::AsyncParametersClient>;
using SPC = Wrap<rclcpp::SyncParametersClient>;
using PEH = Wrap<rclcpp::ParameterEventHandler>;
using PCH = Wrap<rclcpp::ParameterCallbackHandle>;
using PECH = Wrap<rclcpp::ParameterEventCallbackHandle>;
using PS = Wrap<rclcpp::ParameterService>;

constexpr const char * kDescriptor = "rcl_interfaces/msg/ParameterDescriptor";
constexpr const char * kSetResult = "rcl_interfaces/msg/SetParametersResult";
constexpr const char * kListResult = "rcl_interfaces/msg/ListParametersResult";
constexpr const char * kEvent = "rcl_interfaces/msg/ParameterEvent";
constexpr const char * kParameterMsg = "rcl_interfaces/msg/Parameter";
constexpr const char * kValueMsg = "rcl_interfaces/msg/ParameterValue";

const EnumName<rclcpp::ParameterType> kTypes[] = {
  {"not_set", rclcpp::PARAMETER_NOT_SET}, {"bool", rclcpp::PARAMETER_BOOL},
  {"integer", rclcpp::PARAMETER_INTEGER}, {"double", rclcpp::PARAMETER_DOUBLE},
  {"string", rclcpp::PARAMETER_STRING}, {"byte_array", rclcpp::PARAMETER_BYTE_ARRAY},
  {"bool_array", rclcpp::PARAMETER_BOOL_ARRAY},
  {"integer_array", rclcpp::PARAMETER_INTEGER_ARRAY},
  {"double_array", rclcpp::PARAMETER_DOUBLE_ARRAY},
  {"string_array", rclcpp::PARAMETER_STRING_ARRAY}};

const EnumName<rclcpp::ParameterEventsFilter::EventType> kEventTypes[] = {
  {"new", rclcpp::ParameterEventsFilter::EventType::NEW},
  {"deleted", rclcpp::ParameterEventsFilter::EventType::DELETED},
  {"changed", rclcpp::ParameterEventsFilter::EventType::CHANGED}};

bool is_bool(VALUE v) {return v == Qtrue || v == Qfalse;}

bool all(VALUE array, bool (* pred)(VALUE))
{
  for (long i = 0; i < RARRAY_LEN(array); ++i) {
    if (!pred(rb_ary_entry(array, i))) {return false;}
  }
  return true;
}

rclcpp::ParameterType infer_type(VALUE v)
{
  if (NIL_P(v)) {return rclcpp::PARAMETER_NOT_SET;}
  if (is_bool(v)) {return rclcpp::PARAMETER_BOOL;}
  if (RB_INTEGER_TYPE_P(v)) {return rclcpp::PARAMETER_INTEGER;}
  if (RB_FLOAT_TYPE_P(v)) {return rclcpp::PARAMETER_DOUBLE;}
  if (RB_TYPE_P(v, T_STRING)) {
    return rb_enc_get(v) == rb_ascii8bit_encoding() ? rclcpp::PARAMETER_BYTE_ARRAY :
           rclcpp::PARAMETER_STRING;
  }
  if (RB_TYPE_P(v, T_ARRAY)) {
    if (RARRAY_LEN(v) == 0) {rb_raise(rb_eArgError, "empty Array: give the parameter type");}
    if (all(v, is_bool)) {return rclcpp::PARAMETER_BOOL_ARRAY;}
    if (all(v, [](VALUE x) {return static_cast<bool>(RB_INTEGER_TYPE_P(x));})) {
      return rclcpp::PARAMETER_INTEGER_ARRAY;
    }
    if (all(v, [](VALUE x) {return RB_INTEGER_TYPE_P(x) || RB_FLOAT_TYPE_P(x);})) {
      return rclcpp::PARAMETER_DOUBLE_ARRAY;
    }
    if (all(v, [](VALUE x) {return RB_TYPE_P(x, T_STRING);})) {return rclcpp::PARAMETER_STRING_ARRAY;}
  }
  rb_raise(rb_eTypeError, "unsupported parameter value: %" PRIsVALUE, rb_inspect(v));
}

template<class T, class F>
std::vector<T> map_array(VALUE array, F convert)
{
  array = rb_Array(array);
  std::vector<T> out;
  for (long i = 0; i < RARRAY_LEN(array); ++i) {out.push_back(convert(rb_ary_entry(array, i)));}
  return out;
}

bool to_bool(VALUE v)
{
  if (!is_bool(v)) {rb_raise(rb_eTypeError, "expected true or false");}
  return v == Qtrue;
}

template<class T, class F>
VALUE array_to_rb(const std::vector<T> & values, F convert)
{
  VALUE out = rb_ary_new_capa(static_cast<long>(values.size()));
  for (const auto & v : values) {rb_ary_push(out, convert(v));}
  return out;
}

std::vector<std::string> names_of(VALUE names) {return to_strings(names);}

VALUE type_to_rb(rclcpp::ParameterType type) {return to_sym(kTypes, type);}

std::chrono::nanoseconds timeout_of(VALUE timeout)
{
  return NIL_P(timeout) ? std::chrono::nanoseconds(-1) : to_nanoseconds(timeout);
}

// SyncParametersClient takes std::chrono::duration<RepT, RatioT>; a
// floating-point duration selects that public template overload.
using SyncTimeout = std::chrono::duration<double, std::nano>;

SyncTimeout sync_timeout_of(VALUE timeout) {return SyncTimeout(timeout_of(timeout).count());}

VALUE results_to_rb(const std::vector<msg::SetParametersResult> & results)
{
  return array_to_rb(results, [](const auto & r) {return struct_to_hash(kSetResult, r);});
}

VALUE descriptors_to_rb(const std::vector<msg::ParameterDescriptor> & descriptors)
{
  return array_to_rb(descriptors, [](const auto & d) {return struct_to_hash(kDescriptor, d);});
}

VALUE types_to_rb(const std::vector<rclcpp::ParameterType> & types)
{
  return array_to_rb(types, type_to_rb);
}

// Hidden instance variable of a SyncParametersClient holding the executor it
// spins (wrapped), so that a blocking call can be cancelled.
ID id_executor;

// Calls f without the GVL; used for the blocking calls of the
// SyncParametersClient +self+, which spin its executor internally. A Ruby
// interrupt (Ctrl-C, Thread#raise, Timeout) cancels the executor: rclcpp
// then stops waiting for the response and the interrupt is raised.
template<class F>
auto blocking(VALUE self, F && f)
{
  using R = decltype(f());
  auto executor = Wrap<rclcpp::Executor>::ptr(rb_ivar_get(self, id_executor));
  std::optional<R> result;
  std::exception_ptr error;
  without_gvl([&] {
      try {
        result.emplace(f());
      } catch (...) {
        // Rethrown below unless an interrupt (which explains it) is pending.
        error = std::current_exception();
      }
      return true;
    }, [](void * e) {static_cast<rclcpp::Executor *>(e)->cancel();}, executor.get());
  if (error) {std::rethrow_exception(error);}
  return std::move(*result);
}

// ParameterValue

VALUE pv_initialize(VALUE self, VALUE value, VALUE type)
{
  PV::ptr(self) = std::make_shared<rclcpp::ParameterValue>(to_parameter_value(value, type));
  return self;
}

VALUE pv_from_value_msg(VALUE, VALUE hash)
{
  auto m = struct_from_hash<msg::ParameterValue>(kValueMsg, hash);
  return PV::wrap(guard([&] {return rclcpp::ParameterValue(m);}));
}

VALUE pv_type(VALUE self) {return type_to_rb(PV::ref(self).get_type());}
VALUE pv_get(VALUE self) {return parameter_value_to_rb(PV::ref(self));}
VALUE pv_to_value_msg(VALUE self) {return struct_to_hash(kValueMsg, PV::ref(self).to_value_msg());}
VALUE pv_to_s(VALUE self) {return to_rb(rclcpp::to_string(PV::ref(self)));}

VALUE pv_equal(VALUE self, VALUE other)
{
  return to_rb(rb_typeddata_is_kind_of(other, &PV::type) && PV::ref(self) == PV::ref(other));
}

// Parameter

VALUE p_initialize(VALUE self, VALUE name, VALUE value)
{
  auto n = to_str(name);
  auto v = to_parameter_value(value);
  P::ptr(self) = std::make_shared<rclcpp::Parameter>(n, v);
  return self;
}

VALUE p_from_parameter_msg(VALUE, VALUE hash)
{
  auto m = struct_from_hash<msg::Parameter>(kParameterMsg, hash);
  return P::wrap(guard([&] {return rclcpp::Parameter::from_parameter_msg(m);}));
}

VALUE p_name(VALUE self) {return to_rb(P::ref(self).get_name());}
VALUE p_type(VALUE self) {return type_to_rb(P::ref(self).get_type());}
VALUE p_type_name(VALUE self) {return to_rb(P::ref(self).get_type_name());}
VALUE p_parameter_value(VALUE self) {return PV::wrap(P::ref(self).get_parameter_value());}
VALUE p_value(VALUE self) {return parameter_value_to_rb(P::ref(self).get_parameter_value());}
VALUE p_value_to_string(VALUE self) {return to_rb(P::ref(self).value_to_string());}
VALUE p_to_s(VALUE self)
{
  std::ostringstream out;
  out << P::ref(self);
  return to_rb(out.str());
}

VALUE p_to_parameter_msg(VALUE self)
{
  return struct_to_hash(kParameterMsg, P::ref(self).to_parameter_msg());
}

VALUE p_value_message(VALUE self) {return struct_to_hash(kValueMsg, P::ref(self).get_value_message());}

VALUE p_equal(VALUE self, VALUE other)
{
  return to_rb(rb_typeddata_is_kind_of(other, &P::type) && P::ref(self) == P::ref(other));
}

// as_* accessors: the typed getters of rclcpp::Parameter.
#define RBROS2_AS(name) \
  VALUE p_ ## name(VALUE self) \
  { \
    const auto & p = P::ref(self); \
    auto v = guard([&] {return p.name();}); \
    return parameter_value_to_rb(rclcpp::ParameterValue(v)); \
  }

RBROS2_AS(as_bool)
RBROS2_AS(as_int)
RBROS2_AS(as_double)
RBROS2_AS(as_string)
RBROS2_AS(as_byte_array)
RBROS2_AS(as_bool_array)
RBROS2_AS(as_integer_array)
RBROS2_AS(as_double_array)
RBROS2_AS(as_string_array)

// Node parameter API

VALUE n_declare_parameter(VALUE self, VALUE name, VALUE value, VALUE descriptor, VALUE ignore)
{
  auto & node = parameters_interface(self);
  auto n = to_str(name);
  auto d = NIL_P(descriptor) ? msg::ParameterDescriptor() :
    struct_from_hash<msg::ParameterDescriptor>(kDescriptor, descriptor);
  bool ignore_override = RTEST(ignore);
  if (SYMBOL_P(value)) {
    auto type = to_enum(kTypes, value, "parameter type");
    return parameter_value_to_rb(guard([&] {
        return node.declare_parameter(n, type, d, ignore_override);
      }));
  }
  auto v = to_parameter_value(value);
  return parameter_value_to_rb(guard([&] {return node.declare_parameter(n, v, d, ignore_override);}));
}

VALUE n_declare_parameters(VALUE self, VALUE ns, VALUE entries, VALUE ignore)
{
  auto space = to_str(ns);
  std::map<std::string, std::pair<rclcpp::ParameterValue, msg::ParameterDescriptor>> parameters;
  for (long i = 0; i < RARRAY_LEN(entries); ++i) {
    VALUE e = rb_ary_entry(entries, i);
    VALUE descriptor = rb_ary_entry(e, 2);
    parameters[to_str(rb_ary_entry(e, 0))] = {
      to_parameter_value(rb_ary_entry(e, 1)),
      NIL_P(descriptor) ? msg::ParameterDescriptor() :
      struct_from_hash<msg::ParameterDescriptor>(kDescriptor, descriptor)};
  }
  bool ignore_overrides = RTEST(ignore);
  auto values = with_node(self, [&](const auto & node) {
        using NodeT = typename std::decay_t<decltype(node)>::element_type;
        return guard([&] {
            if constexpr (std::is_same_v<NodeT, rclcpp::Node>) {
              return node->declare_parameters(space, parameters, ignore_overrides);
            } else {
              // LifecycleNode::declare_parameters has no ignore_overrides (Jazzy).
              return node->declare_parameters(space, parameters);
            }
          });
      });
  return array_to_rb(values, parameter_value_to_rb);
}

VALUE n_undeclare_parameter(VALUE self, VALUE name)
{
  auto & node = parameters_interface(self);
  auto n = to_str(name);
  guard([&] {node.undeclare_parameter(n);});
  return Qnil;
}

VALUE n_has_parameter(VALUE self, VALUE name)
{
  auto & node = parameters_interface(self);
  auto n = to_str(name);
  return to_rb(guard([&] {return node.has_parameter(n);}));
}

VALUE n_set_parameter(VALUE self, VALUE parameter)
{
  const auto & p = P::ref(parameter);
  return struct_to_hash(kSetResult, with_node(self, [&](const auto & node) {
             return guard([&] {return node->set_parameter(p);});
           }));
}

VALUE n_set_parameters(VALUE self, VALUE parameters)
{
  auto & node = parameters_interface(self);
  auto ps = to_parameters(parameters);
  return results_to_rb(guard([&] {return node.set_parameters(ps);}));
}

VALUE n_set_parameters_atomically(VALUE self, VALUE parameters)
{
  auto & node = parameters_interface(self);
  auto ps = to_parameters(parameters);
  return struct_to_hash(kSetResult, guard([&] {return node.set_parameters_atomically(ps);}));
}

VALUE n_get_parameter(VALUE self, VALUE name)
{
  auto & node = parameters_interface(self);
  auto n = to_str(name);
  return P::wrap(guard([&] {return node.get_parameter(n);}));
}

VALUE n_get_parameter_or(VALUE self, VALUE name, VALUE alternative)
{
  auto n = to_str(name);
  auto alt = to_parameter_value(alternative);
  return parameter_value_to_rb(with_node(self, [&](const auto & node) {
             return guard([&] {return node->get_parameter_or(n, alt);});
           }));
}

VALUE n_get_parameters(VALUE self, VALUE names)
{
  auto & node = parameters_interface(self);
  auto ns = names_of(names);
  return parameters_to_rb(guard([&] {return node.get_parameters(ns);}));
}

VALUE n_get_parameters_by_prefix(VALUE self, VALUE prefix)
{
  auto p = to_str(prefix);
  std::map<std::string, rclcpp::ParameterValue> values;
  bool found = with_node(self, [&](const auto & node) {
        return guard([&] {return node->get_parameters(p, values);});
      });
  if (!found) {return Qnil;}
  VALUE out = rb_hash_new();
  for (const auto & [name, value] : values) {rb_hash_aset(out, to_rb(name), parameter_value_to_rb(value));}
  return out;
}

VALUE n_describe_parameter(VALUE self, VALUE name)
{
  auto n = to_str(name);
  return struct_to_hash(kDescriptor, with_node(self, [&](const auto & node) {
             return guard([&] {return node->describe_parameter(n);});
           }));
}

VALUE n_describe_parameters(VALUE self, VALUE names)
{
  auto & node = parameters_interface(self);
  auto ns = names_of(names);
  return descriptors_to_rb(guard([&] {return node.describe_parameters(ns);}));
}

VALUE n_get_parameter_types(VALUE self, VALUE names)
{
  auto & node = parameters_interface(self);
  auto ns = names_of(names);
  auto types = guard([&] {return node.get_parameter_types(ns);});
  return array_to_rb(types, [](uint8_t t) {return type_to_rb(static_cast<rclcpp::ParameterType>(t));});
}

VALUE n_list_parameters(VALUE self, VALUE prefixes, VALUE depth)
{
  auto & node = parameters_interface(self);
  auto ps = names_of(prefixes);
  auto d = NUM2ULL(depth);
  return struct_to_hash(kListResult, guard([&] {return node.list_parameters(ps, d);}));
}

VALUE n_add_pre_set_parameters_callback(VALUE self, VALUE callback)
{
  auto & node = parameters_interface(self);
  auto cb = make_callback(callback);
  return PreHandle::wrap(guard([&] {
      return node.add_pre_set_parameters_callback([cb](std::vector<rclcpp::Parameter> & ps) {
               (*cb)([&] {return parameters_to_rb(ps);}, [&](VALUE r) {ps = to_parameters(r);});
             });
    }));
}

VALUE n_add_on_set_parameters_callback(VALUE self, VALUE callback)
{
  auto & node = parameters_interface(self);
  auto cb = make_callback(callback);
  return OnHandle::wrap(guard([&] {
      return node.add_on_set_parameters_callback([cb](const std::vector<rclcpp::Parameter> & ps) {
               msg::SetParametersResult result;
               (*cb)([&] {return parameters_to_rb(ps);},
               [&](VALUE r) {result = struct_from_hash<msg::SetParametersResult>(kSetResult, r);});
               return result;
             });
    }));
}

VALUE n_add_post_set_parameters_callback(VALUE self, VALUE callback)
{
  auto & node = parameters_interface(self);
  auto cb = make_callback(callback);
  return PostHandle::wrap(guard([&] {
      return node.add_post_set_parameters_callback([cb](const std::vector<rclcpp::Parameter> & ps) {
               (*cb)([&] {return parameters_to_rb(ps);});
             });
    }));
}

VALUE n_remove_pre_set_parameters_callback(VALUE self, VALUE handle)
{
  auto & node = parameters_interface(self);
  auto * h = PreHandle::ptr(handle).get();
  guard([&] {node.remove_pre_set_parameters_callback(h);});
  return Qnil;
}

VALUE n_remove_on_set_parameters_callback(VALUE self, VALUE handle)
{
  auto & node = parameters_interface(self);
  auto * h = OnHandle::ptr(handle).get();
  guard([&] {node.remove_on_set_parameters_callback(h);});
  return Qnil;
}

VALUE n_remove_post_set_parameters_callback(VALUE self, VALUE handle)
{
  auto & node = parameters_interface(self);
  auto * h = PostHandle::ptr(handle).get();
  guard([&] {node.remove_post_set_parameters_callback(h);});
  return Qnil;
}

// NodeParametersInterface only

VALUE npi_get_parameters_by_prefix(VALUE self, VALUE prefix)
{
  auto & node = parameters_interface(self);
  auto p = to_str(prefix);
  std::map<std::string, rclcpp::Parameter> parameters;
  if (!guard([&] {return node.get_parameters_by_prefix(p, parameters);})) {return Qnil;}
  VALUE out = rb_hash_new();
  for (const auto & [name, parameter] : parameters) {rb_hash_aset(out, to_rb(name), P::wrap(parameter));}
  return out;
}

VALUE npi_parameter_overrides(VALUE self)
{
  auto & node = parameters_interface(self);
  const auto & overrides = node.get_parameter_overrides();
  VALUE out = rb_hash_new();
  for (const auto & [name, value] : overrides) {rb_hash_aset(out, to_rb(name), parameter_value_to_rb(value));}
  return out;
}

// NodeOptions

VALUE no_parameter_overrides(VALUE self) {return parameters_to_rb(NO::ref(self).parameter_overrides());}

// Array of [name, value] pairs taken from a Ruby Hash.
std::vector<rclcpp::Parameter> pairs_to_parameters(VALUE pairs)
{
  std::vector<rclcpp::Parameter> out;
  for (long i = 0; i < RARRAY_LEN(pairs); ++i) {
    VALUE pair = rb_ary_entry(pairs, i);
    auto name = to_str(rb_ary_entry(pair, 0));
    out.emplace_back(name, to_parameter_value(rb_ary_entry(pair, 1)));
  }
  return out;
}

VALUE no_set_parameter_overrides(VALUE self, VALUE parameters)
{
  auto & o = NO::ref(self);
  if (RB_TYPE_P(parameters, T_HASH)) {
    o.parameter_overrides(pairs_to_parameters(rb_funcall(parameters, rb_intern("to_a"), 0)));
  } else {
    o.parameter_overrides(to_parameters(parameters));
  }
  return parameters;
}

VALUE no_append_parameter_override(VALUE self, VALUE name, VALUE value)
{
  auto & o = NO::ref(self);
  auto n = to_str(name);
  auto v = to_parameter_value(value);
  guard([&] {o.append_parameter_override(n, v);});
  return self;
}

VALUE no_parameter_event_publisher_options(VALUE self)
{
  rclcpp::PublisherOptions options;
  static_cast<rclcpp::PublisherOptionsBase &>(options) = NO::ref(self).parameter_event_publisher_options();
  return Wrap<rclcpp::PublisherOptions>::wrap(options);
}

VALUE no_set_parameter_event_publisher_options(VALUE self, VALUE options)
{
  NO::ref(self).parameter_event_publisher_options(Wrap<rclcpp::PublisherOptions>::ref(options));
  return options;
}

// AsyncParametersClient

template<class T>
VALUE async_call(
  VALUE callback, std::function<VALUE(const T &)> convert,
  const std::function<std::shared_future<T>(std::function<void(std::shared_future<T>)>)> & call)
{
  std::function<void(std::shared_future<T>)> on_done = nullptr;
  if (!NIL_P(callback)) {
    auto cb = make_callback(callback);
    on_done = [cb, convert](std::shared_future<T> f) {
        (*cb)([&] {return wrap_future(std::make_shared<TypedFuture<T>>(f, convert));});
      };
  }
  auto future = guard([&] {return call(on_done);});
  return wrap_future(std::make_shared<TypedFuture<T>>(future, convert));
}

VALUE apc_initialize(VALUE self, VALUE node, VALUE remote, VALUE qos, VALUE group)
{
  auto r = to_str(remote);
  const auto & q = Q::ref(qos);
  auto g = to_callback_group(group);
  APC::ptr(self) = with_node(node, [&](const auto & n) {
        return guard([&] {return std::make_shared<rclcpp::AsyncParametersClient>(n, r, q, g);});
      });
  return self;
}

VALUE apc_get_parameters(VALUE self, VALUE names, VALUE callback)
{
  auto c = APC::ptr(self);
  auto ns = names_of(names);
  return async_call<std::vector<rclcpp::Parameter>>(
    callback, parameters_to_rb, [&](auto cb) {return c->get_parameters(ns, cb);});
}

VALUE apc_describe_parameters(VALUE self, VALUE names, VALUE callback)
{
  auto c = APC::ptr(self);
  auto ns = names_of(names);
  return async_call<std::vector<msg::ParameterDescriptor>>(
    callback, descriptors_to_rb, [&](auto cb) {return c->describe_parameters(ns, cb);});
}

VALUE apc_get_parameter_types(VALUE self, VALUE names, VALUE callback)
{
  auto c = APC::ptr(self);
  auto ns = names_of(names);
  return async_call<std::vector<rclcpp::ParameterType>>(
    callback, types_to_rb, [&](auto cb) {return c->get_parameter_types(ns, cb);});
}

VALUE apc_set_parameters(VALUE self, VALUE parameters, VALUE callback)
{
  auto c = APC::ptr(self);
  auto ps = to_parameters(parameters);
  return async_call<std::vector<msg::SetParametersResult>>(
    callback, results_to_rb, [&](auto cb) {return c->set_parameters(ps, cb);});
}

VALUE apc_set_parameters_atomically(VALUE self, VALUE parameters, VALUE callback)
{
  auto c = APC::ptr(self);
  auto ps = to_parameters(parameters);
  return async_call<msg::SetParametersResult>(
    callback, [](const msg::SetParametersResult & r) {return struct_to_hash(kSetResult, r);},
    [&](auto cb) {return c->set_parameters_atomically(ps, cb);});
}

VALUE apc_delete_parameters(VALUE self, VALUE names)
{
  auto c = APC::ptr(self);
  auto ns = names_of(names);
  return async_call<std::vector<msg::SetParametersResult>>(
    Qnil, results_to_rb, [&](auto) {return c->delete_parameters(ns);});
}

rclcpp::ParameterMap to_parameter_map(VALUE hash)
{
  rclcpp::ParameterMap map;
  VALUE keys = rb_funcall(hash, rb_intern("keys"), 0);
  for (long i = 0; i < RARRAY_LEN(keys); ++i) {
    VALUE key = rb_ary_entry(keys, i);
    map[to_str(key)] = to_parameters(rb_hash_aref(hash, key));
  }
  return map;
}

VALUE parameter_map_to_rb(const rclcpp::ParameterMap & map)
{
  VALUE out = rb_hash_new();
  for (const auto & [node, parameters] : map) {rb_hash_aset(out, to_rb(node), parameters_to_rb(parameters));}
  return out;
}

VALUE apc_load_parameters(VALUE self, VALUE source)
{
  auto c = APC::ptr(self);
  if (RB_TYPE_P(source, T_HASH)) {
    auto map = to_parameter_map(source);
    return async_call<std::vector<msg::SetParametersResult>>(
      Qnil, results_to_rb, [&](auto) {return c->load_parameters(map);});
  }
  auto path = to_str(source);
  return async_call<std::vector<msg::SetParametersResult>>(
    Qnil, results_to_rb, [&](auto) {return c->load_parameters(path);});
}

VALUE apc_list_parameters(VALUE self, VALUE prefixes, VALUE depth, VALUE callback)
{
  auto c = APC::ptr(self);
  auto ps = names_of(prefixes);
  auto d = NUM2ULL(depth);
  return async_call<msg::ListParametersResult>(
    callback, [](const msg::ListParametersResult & r) {return struct_to_hash(kListResult, r);},
    [&](auto cb) {return c->list_parameters(ps, d, cb);});
}

VALUE apc_service_is_ready(VALUE self)
{
  auto & c = APC::ref(self);
  return to_rb(guard([&] {return c.service_is_ready();}));
}

template<class C>
VALUE wait_for_service(std::shared_ptr<C> client, VALUE timeout)
{
  auto limit = timeout_of(timeout);
  return to_rb(guard([&] {
      std::atomic<bool> stop{false};
      auto deadline = std::chrono::steady_clock::now() + limit;
      return without_gvl([&] {
               constexpr auto slice = std::chrono::milliseconds(50);
               while (!stop && rclcpp::ok()) {
                 bool forever = limit.count() < 0;
                 auto left = deadline - std::chrono::steady_clock::now();
                 auto step = forever ? slice : std::min<std::chrono::nanoseconds>(slice, left);
                 if (client->wait_for_service(std::max(step, std::chrono::nanoseconds(0)))) {
                   return true;
                 }
                 if (!forever && std::chrono::steady_clock::now() >= deadline) {return false;}
               }
               return false;
             },
             [](void * flag) {*static_cast<std::atomic<bool> *>(flag) = true;}, &stop);
    }));
}

VALUE apc_wait_for_service(VALUE self, VALUE timeout) {return wait_for_service(APC::ptr(self), timeout);}

auto event_callback(VALUE callback)
{
  auto cb = make_callback(callback);
  return [cb](std::shared_ptr<const msg::ParameterEvent> event) {
           (*cb)([&] {return struct_to_hash(kEvent, *event);});
         };
}

VALUE wrap_event_subscription(rclcpp::Subscription<msg::ParameterEvent>::SharedPtr subscription)
{
  return Wrap<rclcpp::SubscriptionBase>::wrap(
    std::static_pointer_cast<rclcpp::SubscriptionBase>(subscription));
}

VALUE apc_on_parameter_event(VALUE self, VALUE qos, VALUE callback)
{
  auto c = APC::ptr(self);
  const auto & q = Q::ref(qos);
  auto cb = event_callback(callback);
  return wrap_event_subscription(guard([&] {return c->on_parameter_event(cb, q);}));
}

VALUE apc_s_on_parameter_event(VALUE, VALUE node, VALUE qos, VALUE callback)
{
  const auto & q = Q::ref(qos);
  auto cb = event_callback(callback);
  return wrap_event_subscription(with_node(node, [&](const auto & n) {
             return guard([&] {return rclcpp::AsyncParametersClient::on_parameter_event(n, cb, q);});
           }));
}

// SyncParametersClient

VALUE spc_initialize(VALUE self, VALUE executor, VALUE node, VALUE remote, VALUE qos)
{
  // Without an executor rclcpp creates a SingleThreadedExecutor itself; it is
  // created here instead, so that blocking() can cancel it.
  if (NIL_P(executor)) {
    executor = Wrap<rclcpp::Executor>::wrap(
      guard([] {return std::make_shared<rclcpp::executors::SingleThreadedExecutor>();}));
  }
  auto e = Wrap<rclcpp::Executor>::ptr(executor);
  auto r = to_str(remote);
  const auto & q = Q::ref(qos);
  SPC::ptr(self) = with_node(node, [&](const auto & n) {
        return guard([&] {return std::make_shared<rclcpp::SyncParametersClient>(e, n, r, q);});
      });
  rb_ivar_set(self, id_executor, executor);
  return self;
}

VALUE spc_get_parameters(VALUE self, VALUE names, VALUE timeout)
{
  auto c = SPC::ptr(self);
  auto ns = names_of(names);
  auto t = sync_timeout_of(timeout);
  return parameters_to_rb(guard([&] {return blocking(self, [&] {return c->get_parameters(ns, t);});}));
}

VALUE spc_has_parameter(VALUE self, VALUE name)
{
  auto c = SPC::ptr(self);
  auto n = to_str(name);
  return to_rb(guard([&] {return blocking(self, [&] {return c->has_parameter(n);});}));
}

VALUE spc_get_parameter(int argc, VALUE * argv, VALUE self)
{
  VALUE name, default_value;
  rb_scan_args(argc, argv, "11", &name, &default_value);
  auto c = SPC::ptr(self);
  auto n = to_str(name);
  if (argc == 1) {
    return parameter_value_to_rb(guard([&] {
        return blocking(self, [&] {return c->get_parameter<rclcpp::ParameterValue>(n);});
      }));
  }
  auto d = to_parameter_value(default_value);
  return parameter_value_to_rb(guard([&] {return blocking(self, [&] {return c->get_parameter(n, d);});}));
}

VALUE spc_describe_parameters(VALUE self, VALUE names, VALUE timeout)
{
  auto c = SPC::ptr(self);
  auto ns = names_of(names);
  auto t = sync_timeout_of(timeout);
  return descriptors_to_rb(guard([&] {return blocking(self, [&] {return c->describe_parameters(ns, t);});}));
}

VALUE spc_get_parameter_types(VALUE self, VALUE names, VALUE timeout)
{
  auto c = SPC::ptr(self);
  auto ns = names_of(names);
  auto t = sync_timeout_of(timeout);
  return types_to_rb(guard([&] {return blocking(self, [&] {return c->get_parameter_types(ns, t);});}));
}

VALUE spc_set_parameters(VALUE self, VALUE parameters, VALUE timeout)
{
  auto c = SPC::ptr(self);
  auto ps = to_parameters(parameters);
  auto t = sync_timeout_of(timeout);
  return results_to_rb(guard([&] {return blocking(self, [&] {return c->set_parameters(ps, t);});}));
}

VALUE spc_set_parameters_atomically(VALUE self, VALUE parameters, VALUE timeout)
{
  auto c = SPC::ptr(self);
  auto ps = to_parameters(parameters);
  auto t = sync_timeout_of(timeout);
  return struct_to_hash(kSetResult, guard([&] {
      return blocking(self, [&] {return c->set_parameters_atomically(ps, t);});
    }));
}

VALUE spc_delete_parameters(VALUE self, VALUE names, VALUE timeout)
{
  auto c = SPC::ptr(self);
  auto ns = names_of(names);
  auto t = sync_timeout_of(timeout);
  return results_to_rb(guard([&] {return blocking(self, [&] {return c->delete_parameters(ns, t);});}));
}

VALUE spc_load_parameters(VALUE self, VALUE path, VALUE timeout)
{
  auto c = SPC::ptr(self);
  auto p = to_str(path);
  auto t = sync_timeout_of(timeout);
  return results_to_rb(guard([&] {return blocking(self, [&] {return c->load_parameters(p, t);});}));
}

VALUE spc_list_parameters(VALUE self, VALUE prefixes, VALUE depth, VALUE timeout)
{
  auto c = SPC::ptr(self);
  auto ps = names_of(prefixes);
  auto d = NUM2ULL(depth);
  auto t = sync_timeout_of(timeout);
  return struct_to_hash(kListResult, guard([&] {
      return blocking(self, [&] {return c->list_parameters(ps, d, t);});
    }));
}

VALUE spc_service_is_ready(VALUE self)
{
  auto & c = SPC::ref(self);
  return to_rb(guard([&] {return c.service_is_ready();}));
}

VALUE spc_wait_for_service(VALUE self, VALUE timeout) {return wait_for_service(SPC::ptr(self), timeout);}

VALUE spc_on_parameter_event(VALUE self, VALUE callback)
{
  auto c = SPC::ptr(self);
  auto cb = event_callback(callback);
  return wrap_event_subscription(guard([&] {return c->on_parameter_event(cb);}));
}

// ParameterEventHandler

VALUE peh_initialize(VALUE self, VALUE node, VALUE qos)
{
  auto n = N::ptr(node);
  const auto & q = Q::ref(qos);
  PEH::ptr(self) = guard([&] {return std::make_shared<rclcpp::ParameterEventHandler>(n, q);});
  return self;
}

VALUE peh_add_parameter_callback(VALUE self, VALUE name, VALUE node_name, VALUE callback)
{
  auto & h = PEH::ref(self);
  auto n = to_str(name);
  auto node = to_str(node_name);
  auto cb = make_callback(callback);
  return PCH::wrap(guard([&] {
      return h.add_parameter_callback(n, [cb](const rclcpp::Parameter & p) {
               (*cb)([&] {return P::wrap(p);});
             }, node);
    }));
}

VALUE peh_remove_parameter_callback(VALUE self, VALUE handle)
{
  auto & h = PEH::ref(self);
  auto ch = PCH::ptr(handle);
  guard([&] {h.remove_parameter_callback(ch);});
  return Qnil;
}

VALUE peh_add_parameter_event_callback(VALUE self, VALUE callback)
{
  auto & h = PEH::ref(self);
  auto cb = make_callback(callback);
  return PECH::wrap(guard([&] {
      return h.add_parameter_event_callback([cb](const msg::ParameterEvent & e) {
               (*cb)([&] {return struct_to_hash(kEvent, e);});
             });
    }));
}

VALUE peh_remove_parameter_event_callback(VALUE self, VALUE handle)
{
  auto & h = PEH::ref(self);
  auto ch = PECH::ptr(handle);
  guard([&] {h.remove_parameter_event_callback(ch);});
  return Qnil;
}

VALUE peh_get_parameter_from_event(VALUE, VALUE event, VALUE name, VALUE node_name)
{
  auto e = struct_from_hash<msg::ParameterEvent>(kEvent, event);
  auto n = to_str(name);
  auto node = to_str(node_name);
  return P::wrap(guard([&] {return rclcpp::ParameterEventHandler::get_parameter_from_event(e, n, node);}));
}

VALUE peh_get_parameters_from_event(VALUE, VALUE event)
{
  auto e = struct_from_hash<msg::ParameterEvent>(kEvent, event);
  return parameters_to_rb(guard([&] {return rclcpp::ParameterEventHandler::get_parameters_from_event(e);}));
}

VALUE pch_parameter_name(VALUE self) {return to_rb(PCH::ref(self).parameter_name);}
VALUE pch_node_name(VALUE self) {return to_rb(PCH::ref(self).node_name);}

// ParameterEventsFilter

using PEF = Wrap<rclcpp::ParameterEventsFilter>;

VALUE pef_initialize(VALUE self, VALUE event, VALUE names, VALUE types)
{
  auto e = std::make_shared<const msg::ParameterEvent>(
    struct_from_hash<msg::ParameterEvent>(kEvent, event));
  auto ns = names_of(names);
  auto ts = map_array<rclcpp::ParameterEventsFilter::EventType>(
    types, [](VALUE t) {return to_enum(kEventTypes, t, "event type");});
  PEF::ptr(self) = guard([&] {return std::make_shared<rclcpp::ParameterEventsFilter>(e, ns, ts);});
  return self;
}

VALUE pef_events(VALUE self)
{
  VALUE out = rb_ary_new();
  for (const auto & [type, parameter] : PEF::ref(self).get_events()) {
    rb_ary_push(out, rb_ary_new_from_args(2, to_sym(kEventTypes, type), struct_to_hash(kParameterMsg, *parameter)));
  }
  return out;
}

// ParameterService

VALUE ps_initialize(VALUE self, VALUE node, VALUE qos)
{
  auto n = N::ptr(node);
  const auto & q = Q::ref(qos);
  PS::ptr(self) = guard([&] {
      return std::make_shared<rclcpp::ParameterService>(
        n->get_node_base_interface(), n->get_node_services_interface(),
        n->get_node_parameters_interface().get(), q);
    });
  return self;
}

// Parameter maps

VALUE m_parameter_map_from_yaml_file(VALUE, VALUE path, VALUE node_fqn)
{
  auto p = to_str(path);
  std::optional<std::string> fqn;
  if (!NIL_P(node_fqn)) {fqn = to_str(node_fqn);}
  return parameter_map_to_rb(guard([&] {
      return rclcpp::parameter_map_from_yaml_file(p, fqn ? fqn->c_str() : nullptr);
    }));
}

VALUE m_parameters_from_map(VALUE, VALUE map, VALUE node_fqn)
{
  auto m = to_parameter_map(map);
  std::optional<std::string> fqn;
  if (!NIL_P(node_fqn)) {fqn = to_str(node_fqn);}
  return parameters_to_rb(guard([&] {return rclcpp::parameters_from_map(m, fqn ? fqn->c_str() : nullptr);}));
}

}  // namespace

rclcpp::ParameterValue to_parameter_value(VALUE v, VALUE type)
{
  if (rb_typeddata_is_kind_of(v, &PV::type)) {return PV::ref(v);}
  auto t = NIL_P(type) ? infer_type(v) : to_enum(kTypes, type, "parameter type");
  switch (t) {
    case rclcpp::PARAMETER_NOT_SET: return rclcpp::ParameterValue();
    case rclcpp::PARAMETER_BOOL: return rclcpp::ParameterValue(to_bool(v));
    case rclcpp::PARAMETER_INTEGER: return rclcpp::ParameterValue(static_cast<int64_t>(NUM2LL(v)));
    case rclcpp::PARAMETER_DOUBLE: return rclcpp::ParameterValue(NUM2DBL(v));
    case rclcpp::PARAMETER_STRING: return rclcpp::ParameterValue(to_str(rb_String(v)));
    case rclcpp::PARAMETER_BYTE_ARRAY: {
        if (RB_TYPE_P(v, T_STRING)) {
          auto * p = reinterpret_cast<const uint8_t *>(RSTRING_PTR(v));
          return rclcpp::ParameterValue(std::vector<uint8_t>(p, p + RSTRING_LEN(v)));
        }
        return rclcpp::ParameterValue(map_array<uint8_t>(v, [](VALUE x) {return NUM2CHR(x);}));
      }
    case rclcpp::PARAMETER_BOOL_ARRAY: return rclcpp::ParameterValue(map_array<bool>(v, to_bool));
    case rclcpp::PARAMETER_INTEGER_ARRAY:
      return rclcpp::ParameterValue(map_array<int64_t>(v, [](VALUE x) {return static_cast<int64_t>(NUM2LL(x));}));
    case rclcpp::PARAMETER_DOUBLE_ARRAY:
      return rclcpp::ParameterValue(map_array<double>(v, [](VALUE x) {return NUM2DBL(x);}));
    case rclcpp::PARAMETER_STRING_ARRAY:
      return rclcpp::ParameterValue(map_array<std::string>(v, [](VALUE x) {return to_str(rb_String(x));}));
  }
  rb_raise(rb_eArgError, "unsupported parameter type");
}

VALUE parameter_value_to_rb(const rclcpp::ParameterValue & value)
{
  switch (value.get_type()) {
    case rclcpp::PARAMETER_NOT_SET: return Qnil;
    case rclcpp::PARAMETER_BOOL: return to_rb(value.get<bool>());
    case rclcpp::PARAMETER_INTEGER: return LL2NUM(value.get<int64_t>());
    case rclcpp::PARAMETER_DOUBLE: return DBL2NUM(value.get<double>());
    case rclcpp::PARAMETER_STRING: return to_rb(value.get<std::string>());
    case rclcpp::PARAMETER_BYTE_ARRAY: {
        const auto & bytes = value.get<std::vector<uint8_t>>();
        return rb_str_new(reinterpret_cast<const char *>(bytes.data()), static_cast<long>(bytes.size()));
      }
    case rclcpp::PARAMETER_BOOL_ARRAY:
      return array_to_rb(value.get<std::vector<bool>>(), [](bool b) {return to_rb(b);});
    case rclcpp::PARAMETER_INTEGER_ARRAY:
      return array_to_rb(value.get<std::vector<int64_t>>(), [](int64_t i) {return LL2NUM(i);});
    case rclcpp::PARAMETER_DOUBLE_ARRAY:
      return array_to_rb(value.get<std::vector<double>>(), [](double d) {return DBL2NUM(d);});
    case rclcpp::PARAMETER_STRING_ARRAY:
      return to_rb(value.get<std::vector<std::string>>());
  }
  return Qnil;
}

std::vector<rclcpp::Parameter> to_parameters(VALUE array)
{
  return map_array<rclcpp::Parameter>(array, [](VALUE p) {return P::ref(p);});
}

VALUE parameters_to_rb(const std::vector<rclcpp::Parameter> & parameters)
{
  return array_to_rb(parameters, [](const rclcpp::Parameter & p) {return P::wrap(p);});
}

void init_parameters()
{
  id_executor = rb_intern("__executor");
  VALUE pv = PV::define("ParameterValue");
  rb_define_private_method(pv, "native_initialize", RUBY_METHOD_FUNC(pv_initialize), 2);
  rb_define_singleton_method(pv, "native_from_value_msg", RUBY_METHOD_FUNC(pv_from_value_msg), 1);
  rb_define_method(pv, "type", RUBY_METHOD_FUNC(pv_type), 0);
  rb_define_method(pv, "get", RUBY_METHOD_FUNC(pv_get), 0);
  rb_define_private_method(pv, "native_to_value_msg", RUBY_METHOD_FUNC(pv_to_value_msg), 0);
  rb_define_method(pv, "to_s", RUBY_METHOD_FUNC(pv_to_s), 0);
  rb_define_method(pv, "==", RUBY_METHOD_FUNC(pv_equal), 1);

  VALUE p = P::define("Parameter");
  rb_define_private_method(p, "native_initialize", RUBY_METHOD_FUNC(p_initialize), 2);
  rb_define_singleton_method(p, "native_from_parameter_msg", RUBY_METHOD_FUNC(p_from_parameter_msg), 1);
  rb_define_method(p, "name", RUBY_METHOD_FUNC(p_name), 0);
  rb_define_method(p, "type", RUBY_METHOD_FUNC(p_type), 0);
  rb_define_method(p, "type_name", RUBY_METHOD_FUNC(p_type_name), 0);
  rb_define_method(p, "parameter_value", RUBY_METHOD_FUNC(p_parameter_value), 0);
  rb_define_method(p, "value", RUBY_METHOD_FUNC(p_value), 0);
  rb_define_method(p, "value_to_string", RUBY_METHOD_FUNC(p_value_to_string), 0);
  rb_define_method(p, "to_s", RUBY_METHOD_FUNC(p_to_s), 0);
  rb_define_private_method(p, "native_to_parameter_msg", RUBY_METHOD_FUNC(p_to_parameter_msg), 0);
  rb_define_private_method(p, "native_value_message", RUBY_METHOD_FUNC(p_value_message), 0);
  rb_define_method(p, "==", RUBY_METHOD_FUNC(p_equal), 1);
#define RBROS2_DEFINE_AS(name) rb_define_method(p, #name, RUBY_METHOD_FUNC(p_ ## name), 0);
  RBROS2_DEFINE_AS(as_bool) RBROS2_DEFINE_AS(as_int) RBROS2_DEFINE_AS(as_double)
  RBROS2_DEFINE_AS(as_string) RBROS2_DEFINE_AS(as_byte_array) RBROS2_DEFINE_AS(as_bool_array)
  RBROS2_DEFINE_AS(as_integer_array) RBROS2_DEFINE_AS(as_double_array)
  RBROS2_DEFINE_AS(as_string_array)

  VALUE n = mNodeMethods;
  VALUE npi = Wrap<rclcpp::node_interfaces::NodeParametersInterface>::klass;
  for (VALUE k : {n, npi}) {
#define priv(name, fn, argc) rb_define_private_method(k, name, fn, argc)
    priv("native_declare_parameter", RUBY_METHOD_FUNC(n_declare_parameter), 4);
    rb_define_method(k, "undeclare_parameter", RUBY_METHOD_FUNC(n_undeclare_parameter), 1);
    rb_define_method(k, "parameter?", RUBY_METHOD_FUNC(n_has_parameter), 1);
    priv("native_set_parameters", RUBY_METHOD_FUNC(n_set_parameters), 1);
    priv("native_set_parameters_atomically", RUBY_METHOD_FUNC(n_set_parameters_atomically), 1);
    rb_define_method(k, "get_parameter", RUBY_METHOD_FUNC(n_get_parameter), 1);
    priv("native_get_parameters", RUBY_METHOD_FUNC(n_get_parameters), 1);
    priv("native_describe_parameters", RUBY_METHOD_FUNC(n_describe_parameters), 1);
    rb_define_method(k, "get_parameter_types", RUBY_METHOD_FUNC(n_get_parameter_types), 1);
    priv("native_list_parameters", RUBY_METHOD_FUNC(n_list_parameters), 2);
    priv("native_add_pre_set_parameters_callback", RUBY_METHOD_FUNC(n_add_pre_set_parameters_callback), 1);
    priv("native_add_on_set_parameters_callback", RUBY_METHOD_FUNC(n_add_on_set_parameters_callback), 1);
    priv("native_add_post_set_parameters_callback", RUBY_METHOD_FUNC(n_add_post_set_parameters_callback), 1);
    rb_define_method(k, "remove_pre_set_parameters_callback",
                     RUBY_METHOD_FUNC(n_remove_pre_set_parameters_callback), 1);
    rb_define_method(k, "remove_on_set_parameters_callback",
                     RUBY_METHOD_FUNC(n_remove_on_set_parameters_callback), 1);
    rb_define_method(k, "remove_post_set_parameters_callback",
                     RUBY_METHOD_FUNC(n_remove_post_set_parameters_callback), 1);
#undef priv
  }
  rb_define_private_method(n, "native_declare_parameters", RUBY_METHOD_FUNC(n_declare_parameters), 3);
  rb_define_private_method(n, "native_set_parameter", RUBY_METHOD_FUNC(n_set_parameter), 1);
  rb_define_method(n, "get_parameter_or", RUBY_METHOD_FUNC(n_get_parameter_or), 2);
  rb_define_private_method(n, "native_get_parameters_by_prefix", RUBY_METHOD_FUNC(n_get_parameters_by_prefix), 1);
  rb_define_private_method(n, "native_describe_parameter", RUBY_METHOD_FUNC(n_describe_parameter), 1);
  rb_define_method(npi, "get_parameters_by_prefix", RUBY_METHOD_FUNC(npi_get_parameters_by_prefix), 1);
  rb_define_method(npi, "parameter_overrides", RUBY_METHOD_FUNC(npi_parameter_overrides), 0);

  for (VALUE h : {PreHandle::define("PreSetParametersCallbackHandle"),
      OnHandle::define("OnSetParametersCallbackHandle"),
      PostHandle::define("PostSetParametersCallbackHandle")})
  {
    rb_undef_alloc_func(h);
  }

  VALUE no = NO::klass;
  rb_define_method(no, "parameter_overrides", RUBY_METHOD_FUNC(no_parameter_overrides), 0);
  rb_define_method(no, "parameter_overrides=", RUBY_METHOD_FUNC(no_set_parameter_overrides), 1);
  rb_define_method(no, "append_parameter_override", RUBY_METHOD_FUNC(no_append_parameter_override), 2);
  rb_define_method(no, "parameter_event_publisher_options",
                   RUBY_METHOD_FUNC(no_parameter_event_publisher_options), 0);
  rb_define_method(no, "parameter_event_publisher_options=",
                   RUBY_METHOD_FUNC(no_set_parameter_event_publisher_options), 1);

  VALUE apc = APC::define("AsyncParametersClient");
  rb_define_private_method(apc, "native_initialize", RUBY_METHOD_FUNC(apc_initialize), 4);
  rb_define_private_method(apc, "native_get_parameters", RUBY_METHOD_FUNC(apc_get_parameters), 2);
  rb_define_private_method(apc, "native_describe_parameters", RUBY_METHOD_FUNC(apc_describe_parameters), 2);
  rb_define_private_method(apc, "native_get_parameter_types", RUBY_METHOD_FUNC(apc_get_parameter_types), 2);
  rb_define_private_method(apc, "native_set_parameters", RUBY_METHOD_FUNC(apc_set_parameters), 2);
  rb_define_private_method(apc, "native_set_parameters_atomically",
                           RUBY_METHOD_FUNC(apc_set_parameters_atomically), 2);
  rb_define_private_method(apc, "native_delete_parameters", RUBY_METHOD_FUNC(apc_delete_parameters), 1);
  rb_define_private_method(apc, "native_load_parameters", RUBY_METHOD_FUNC(apc_load_parameters), 1);
  rb_define_private_method(apc, "native_list_parameters", RUBY_METHOD_FUNC(apc_list_parameters), 3);
  rb_define_method(apc, "service_is_ready?", RUBY_METHOD_FUNC(apc_service_is_ready), 0);
  rb_define_private_method(apc, "native_wait_for_service", RUBY_METHOD_FUNC(apc_wait_for_service), 1);
  rb_define_private_method(apc, "native_on_parameter_event", RUBY_METHOD_FUNC(apc_on_parameter_event), 2);
  rb_define_singleton_method(apc, "native_on_parameter_event", RUBY_METHOD_FUNC(apc_s_on_parameter_event), 3);

  VALUE spc = SPC::define("SyncParametersClient");
  rb_define_private_method(spc, "native_initialize", RUBY_METHOD_FUNC(spc_initialize), 4);
  rb_define_private_method(spc, "native_get_parameters", RUBY_METHOD_FUNC(spc_get_parameters), 2);
  rb_define_method(spc, "parameter?", RUBY_METHOD_FUNC(spc_has_parameter), 1);
  rb_define_method(spc, "get_parameter", RUBY_METHOD_FUNC(spc_get_parameter), -1);
  rb_define_private_method(spc, "native_describe_parameters", RUBY_METHOD_FUNC(spc_describe_parameters), 2);
  rb_define_private_method(spc, "native_get_parameter_types", RUBY_METHOD_FUNC(spc_get_parameter_types), 2);
  rb_define_private_method(spc, "native_set_parameters", RUBY_METHOD_FUNC(spc_set_parameters), 2);
  rb_define_private_method(spc, "native_set_parameters_atomically",
                           RUBY_METHOD_FUNC(spc_set_parameters_atomically), 2);
  rb_define_private_method(spc, "native_delete_parameters", RUBY_METHOD_FUNC(spc_delete_parameters), 2);
  rb_define_private_method(spc, "native_load_parameters", RUBY_METHOD_FUNC(spc_load_parameters), 2);
  rb_define_private_method(spc, "native_list_parameters", RUBY_METHOD_FUNC(spc_list_parameters), 3);
  rb_define_method(spc, "service_is_ready?", RUBY_METHOD_FUNC(spc_service_is_ready), 0);
  rb_define_private_method(spc, "native_wait_for_service", RUBY_METHOD_FUNC(spc_wait_for_service), 1);
  rb_define_private_method(spc, "native_on_parameter_event", RUBY_METHOD_FUNC(spc_on_parameter_event), 1);

  VALUE peh = PEH::define("ParameterEventHandler");
  rb_define_private_method(peh, "native_initialize", RUBY_METHOD_FUNC(peh_initialize), 2);
  rb_define_private_method(peh, "native_add_parameter_callback", RUBY_METHOD_FUNC(peh_add_parameter_callback), 3);
  rb_define_method(peh, "remove_parameter_callback", RUBY_METHOD_FUNC(peh_remove_parameter_callback), 1);
  rb_define_private_method(peh, "native_add_parameter_event_callback",
                           RUBY_METHOD_FUNC(peh_add_parameter_event_callback), 1);
  rb_define_method(peh, "remove_parameter_event_callback",
                   RUBY_METHOD_FUNC(peh_remove_parameter_event_callback), 1);
  rb_define_singleton_method(peh, "native_get_parameter_from_event",
                             RUBY_METHOD_FUNC(peh_get_parameter_from_event), 3);
  rb_define_singleton_method(peh, "native_get_parameters_from_event",
                             RUBY_METHOD_FUNC(peh_get_parameters_from_event), 1);

  VALUE pch = PCH::define("ParameterCallbackHandle");
  rb_undef_alloc_func(pch);
  rb_define_method(pch, "parameter_name", RUBY_METHOD_FUNC(pch_parameter_name), 0);
  rb_define_method(pch, "node_name", RUBY_METHOD_FUNC(pch_node_name), 0);
  rb_undef_alloc_func(PECH::define("ParameterEventCallbackHandle"));

  VALUE pef = PEF::define("ParameterEventsFilter");
  rb_define_private_method(pef, "native_initialize", RUBY_METHOD_FUNC(pef_initialize), 3);
  rb_define_private_method(pef, "native_events", RUBY_METHOD_FUNC(pef_events), 0);

  VALUE ps = PS::define("ParameterService");
  rb_define_private_method(ps, "native_initialize", RUBY_METHOD_FUNC(ps_initialize), 2);

  rb_define_module_function(mRbROS2, "native_parameter_map_from_yaml_file",
                            RUBY_METHOD_FUNC(m_parameter_map_from_yaml_file), 2);
  rb_define_module_function(mRbROS2, "native_parameters_from_map",
                            RUBY_METHOD_FUNC(m_parameters_from_map), 2);
}

}  // namespace rbros2
