// rclcpp::QoS, predefined QoS profiles and rclcpp::qos_check_compatible.
#include "rbros2.hpp"

#include <array>

namespace rbros2
{
namespace
{

using Q = Wrap<rclcpp::QoS>;
using D = Wrap<rclcpp::Duration>;

const EnumName<rclcpp::HistoryPolicy> kHistory[] = {
  {"keep_last", rclcpp::HistoryPolicy::KeepLast}, {"keep_all", rclcpp::HistoryPolicy::KeepAll},
  {"system_default", rclcpp::HistoryPolicy::SystemDefault},
  {"unknown", rclcpp::HistoryPolicy::Unknown}};

const EnumName<rclcpp::ReliabilityPolicy> kReliability[] = {
  {"best_effort", rclcpp::ReliabilityPolicy::BestEffort},
  {"reliable", rclcpp::ReliabilityPolicy::Reliable},
  {"system_default", rclcpp::ReliabilityPolicy::SystemDefault},
  {"best_available", rclcpp::ReliabilityPolicy::BestAvailable},
  {"unknown", rclcpp::ReliabilityPolicy::Unknown}};

const EnumName<rclcpp::DurabilityPolicy> kDurability[] = {
  {"volatile", rclcpp::DurabilityPolicy::Volatile},
  {"transient_local", rclcpp::DurabilityPolicy::TransientLocal},
  {"system_default", rclcpp::DurabilityPolicy::SystemDefault},
  {"best_available", rclcpp::DurabilityPolicy::BestAvailable},
  {"unknown", rclcpp::DurabilityPolicy::Unknown}};

const EnumName<rclcpp::LivelinessPolicy> kLiveliness[] = {
  {"automatic", rclcpp::LivelinessPolicy::Automatic},
  {"manual_by_topic", rclcpp::LivelinessPolicy::ManualByTopic},
  {"system_default", rclcpp::LivelinessPolicy::SystemDefault},
  {"best_available", rclcpp::LivelinessPolicy::BestAvailable},
  {"unknown", rclcpp::LivelinessPolicy::Unknown}};

const EnumName<rclcpp::QoSCompatibility> kCompatibility[] = {
  {"ok", rclcpp::QoSCompatibility::Ok}, {"warning", rclcpp::QoSCompatibility::Warning},
  {"error", rclcpp::QoSCompatibility::Error}};

// history: :keep_last with depth, or :keep_all
rclcpp::QoSInitialization to_initialization(VALUE history, VALUE depth)
{
  if (to_enum(kHistory, history, "history policy") == rclcpp::HistoryPolicy::KeepAll) {
    return rclcpp::KeepAll();
  }
  return rclcpp::KeepLast(NUM2SIZET(depth));
}

VALUE q_initialize(VALUE self, VALUE history, VALUE depth)
{
  auto init = to_initialization(history, depth);
  Q::ptr(self) = guard([&] {return std::make_shared<rclcpp::QoS>(init);});
  return self;
}

VALUE q_initialize_profile(VALUE self, VALUE profile, VALUE history, VALUE depth)
{
  ID id = rb_sym2id(profile);
  bool custom = !NIL_P(history);
  auto init = custom ? to_initialization(history, depth) : rclcpp::QoSInitialization(
    RMW_QOS_POLICY_HISTORY_KEEP_LAST, 1);
  auto make = [&](auto deflt) -> std::shared_ptr<rclcpp::QoS> {
      using P = decltype(deflt);
      return custom ? std::make_shared<P>(init) : std::make_shared<P>();
    };
  std::shared_ptr<rclcpp::QoS> qos;
  if (id == rb_intern("sensor_data")) {
    qos = guard([&] {return make(rclcpp::SensorDataQoS());});
  } else if (id == rb_intern("parameters")) {
    qos = guard([&] {return make(rclcpp::ParametersQoS());});
  } else if (id == rb_intern("services")) {
    qos = guard([&] {return make(rclcpp::ServicesQoS());});
  } else if (id == rb_intern("parameter_events")) {
    qos = guard([&] {return make(rclcpp::ParameterEventsQoS());});
  } else if (id == rb_intern("rosout")) {
    qos = guard([&] {return make(rclcpp::RosoutQoS());});
  } else if (id == rb_intern("system_defaults")) {
    qos = guard([&] {return make(rclcpp::SystemDefaultsQoS());});
  } else if (id == rb_intern("clock")) {
    qos = guard([&] {return make(rclcpp::ClockQoS());});
  } else if (id == rb_intern("best_available")) {
    qos = guard([&] {return std::make_shared<rclcpp::BestAvailableQoS>();});
  } else {
    rb_raise(rb_eArgError, "unknown QoS profile: %" PRIsVALUE, profile);
  }
  Q::ptr(self) = qos;
  return self;
}

#define RBROS2_QOS_ACTION(name) \
  VALUE q_ ## name(VALUE self) \
  { \
    Q::ref(self).name(); \
    return self; \
  }

RBROS2_QOS_ACTION(keep_all)
RBROS2_QOS_ACTION(reliable)
RBROS2_QOS_ACTION(best_effort)
RBROS2_QOS_ACTION(reliability_best_available)
RBROS2_QOS_ACTION(durability_volatile)
RBROS2_QOS_ACTION(transient_local)
RBROS2_QOS_ACTION(durability_best_available)

VALUE q_keep_last(VALUE self, VALUE depth)
{
  Q::ref(self).keep_last(NUM2SIZET(depth));
  return self;
}

VALUE q_depth(VALUE self) {return SIZET2NUM(Q::ref(self).depth());}

// Getter without argument, chainable setter with one (as in rclcpp).
#define RBROS2_QOS_POLICY(name, table, what) \
  VALUE q_ ## name(int argc, VALUE * argv, VALUE self) \
  { \
    VALUE value; \
    rb_scan_args(argc, argv, "01", &value); \
    auto & q = Q::ref(self); \
    if (argc == 0) {return to_sym(table, q.name());} \
    q.name(to_enum(table, value, what)); \
    return self; \
  }

RBROS2_QOS_POLICY(history, kHistory, "history policy")
RBROS2_QOS_POLICY(reliability, kReliability, "reliability policy")
RBROS2_QOS_POLICY(durability, kDurability, "durability policy")
RBROS2_QOS_POLICY(liveliness, kLiveliness, "liveliness policy")

#define RBROS2_QOS_DURATION(name) \
  VALUE q_ ## name(int argc, VALUE * argv, VALUE self) \
  { \
    VALUE value; \
    rb_scan_args(argc, argv, "01", &value); \
    auto & q = Q::ref(self); \
    if (argc == 0) {return D::wrap(q.name());} \
    q.name(D::ref(value)); \
    return self; \
  }

RBROS2_QOS_DURATION(deadline)
RBROS2_QOS_DURATION(lifespan)
RBROS2_QOS_DURATION(liveliness_lease_duration)

VALUE q_avoid_ros_namespace_conventions(int argc, VALUE * argv, VALUE self)
{
  VALUE value;
  rb_scan_args(argc, argv, "01", &value);
  auto & q = Q::ref(self);
  if (argc == 0) {return to_rb(q.avoid_ros_namespace_conventions());}
  q.avoid_ros_namespace_conventions(RTEST(value));
  return self;
}

VALUE q_equal(VALUE self, VALUE other)
{
  if (!rb_typeddata_is_kind_of(other, &Q::type)) {return Qfalse;}
  return to_rb(Q::ref(self) == Q::ref(other));
}

VALUE m_qos_check_compatible(VALUE, VALUE pub, VALUE sub)
{
  const auto & p = Q::ref(pub);
  const auto & s = Q::ref(sub);
  auto result = guard([&] {return rclcpp::qos_check_compatible(p, s);});
  return rb_ary_new_from_args(2, to_sym(kCompatibility, result.compatibility), to_rb(result.reason));
}

// QosOverridingOptions

using QOO = Wrap<rclcpp::QosOverridingOptions>;
using Kind = rclcpp::QosPolicyKind;

const EnumName<Kind> kPolicyKinds[] = {
  {"avoid_ros_namespace_conventions", Kind::AvoidRosNamespaceConventions},
  {"deadline", Kind::Deadline}, {"depth", Kind::Depth}, {"durability", Kind::Durability},
  {"history", Kind::History}, {"lifespan", Kind::Lifespan}, {"liveliness", Kind::Liveliness},
  {"liveliness_lease_duration", Kind::LivelinessLeaseDuration},
  {"reliability", Kind::Reliability}, {"invalid", Kind::Invalid}};

constexpr const char * kSetResult = "rcl_interfaces/msg/SetParametersResult";

// QosCallback target running a Ruby proc; the proc returns a
// SetParametersResult (message or Hash).
struct QosValidation
{
  CallbackPtr callback;
  rclcpp::QosCallbackResult operator()(const rclcpp::QoS & qos) const
  {
    rclcpp::QosCallbackResult result;
    (*callback)(
      [&] {return Q::wrap(qos);},
      [&](VALUE r) {
        result = struct_from_hash<rclcpp::QosCallbackResult>(
          kSetResult, rb_funcall(r, rb_intern("to_h"), 0));
      });
    return result;
  }
};

// The constructor takes an std::initializer_list: build one for each size.
constexpr size_t kMaxPolicyKinds = sizeof(kPolicyKinds) / sizeof(kPolicyKinds[0]);

template<size_t... I>
rclcpp::QosOverridingOptions make_options(
  const std::vector<Kind> & kinds, rclcpp::QosCallback callback, std::string id,
  std::index_sequence<I...>)
{
  return rclcpp::QosOverridingOptions({kinds[I]...}, std::move(callback), std::move(id));
}

template<size_t... N>
rclcpp::QosOverridingOptions make_options(
  const std::vector<Kind> & kinds, rclcpp::QosCallback callback, std::string id,
  std::index_sequence<N...>, std::true_type)
{
  using Maker = rclcpp::QosOverridingOptions (*)(
    const std::vector<Kind> &, rclcpp::QosCallback, std::string);
  static const Maker makers[] = {
    [](const std::vector<Kind> & k, rclcpp::QosCallback c, std::string i) {
      return make_options(k, std::move(c), std::move(i), std::make_index_sequence<N>{});
    }...};
  return makers[kinds.size()](kinds, std::move(callback), std::move(id));
}

rclcpp::QosCallback to_qos_callback(VALUE proc)
{
  if (NIL_P(proc)) {return nullptr;}
  return QosValidation{make_callback(proc)};
}

VALUE qoo_initialize(VALUE self, VALUE policy_kinds, VALUE callback, VALUE id)
{
  policy_kinds = rb_Array(policy_kinds);
  auto count = static_cast<size_t>(RARRAY_LEN(policy_kinds));
  if (count > kMaxPolicyKinds) {rb_raise(rb_eArgError, "at most %zu QoS policy kinds", kMaxPolicyKinds);}
  std::array<Kind, kMaxPolicyKinds> given{};
  for (size_t k = 0; k < count; ++k) {
    given[k] = to_enum(kPolicyKinds, rb_ary_entry(policy_kinds, static_cast<long>(k)), "QoS policy kind");
  }
  VALUE id_str = rb_String(id);
  std::vector<Kind> kinds(given.begin(), given.begin() + static_cast<std::ptrdiff_t>(count));
  auto cb = to_qos_callback(callback);
  auto i = to_str(id_str);
  QOO::ptr(self) = guard([&] {
      return std::make_shared<rclcpp::QosOverridingOptions>(make_options(
        kinds, cb, i, std::make_index_sequence<kMaxPolicyKinds + 1>{}, std::true_type{}));
    });
  return self;
}

VALUE qoo_with_default_policies(VALUE klass, VALUE callback, VALUE id)
{
  auto cb = to_qos_callback(callback);
  auto i = to_str(id);
  VALUE v = QOO::alloc(klass);
  QOO::ptr(v) = guard([&] {
      return std::make_shared<rclcpp::QosOverridingOptions>(
        rclcpp::QosOverridingOptions::with_default_policies(cb, i));
    });
  return v;
}

VALUE qoo_id(VALUE self) {return to_rb(QOO::ref(self).get_id());}

VALUE qoo_policy_kinds(VALUE self)
{
  VALUE out = rb_ary_new();
  for (auto kind : QOO::ref(self).get_policy_kinds()) {rb_ary_push(out, to_sym(kPolicyKinds, kind));}
  return out;
}

VALUE qoo_validation_callback(VALUE self)
{
  const auto * target = QOO::ref(self).get_validation_callback().target<QosValidation>();
  return target ? target->callback->proc() : Qnil;
}

VALUE m_qos_policy_kind_to_cstr(VALUE, VALUE kind)
{
  auto k = to_enum(kPolicyKinds, kind, "QoS policy kind");
  const char * name = rclcpp::qos_policy_kind_to_cstr(k);
  return name ? rb_utf8_str_new_cstr(name) : Qnil;
}

}  // namespace

void init_qos()
{
  VALUE q = Q::define("QoS");
  rb_define_private_method(q, "native_initialize", RUBY_METHOD_FUNC(q_initialize), 2);
  rb_define_private_method(q, "native_initialize_profile", RUBY_METHOD_FUNC(q_initialize_profile), 3);
  rb_define_method(q, "keep_last", RUBY_METHOD_FUNC(q_keep_last), 1);
  rb_define_method(q, "keep_all", RUBY_METHOD_FUNC(q_keep_all), 0);
  rb_define_method(q, "reliable", RUBY_METHOD_FUNC(q_reliable), 0);
  rb_define_method(q, "best_effort", RUBY_METHOD_FUNC(q_best_effort), 0);
  rb_define_method(q, "reliability_best_available", RUBY_METHOD_FUNC(q_reliability_best_available), 0);
  rb_define_method(q, "durability_volatile", RUBY_METHOD_FUNC(q_durability_volatile), 0);
  rb_define_method(q, "transient_local", RUBY_METHOD_FUNC(q_transient_local), 0);
  rb_define_method(q, "durability_best_available", RUBY_METHOD_FUNC(q_durability_best_available), 0);
  rb_define_method(q, "depth", RUBY_METHOD_FUNC(q_depth), 0);
  rb_define_method(q, "history", RUBY_METHOD_FUNC(q_history), -1);
  rb_define_method(q, "reliability", RUBY_METHOD_FUNC(q_reliability), -1);
  rb_define_method(q, "durability", RUBY_METHOD_FUNC(q_durability), -1);
  rb_define_method(q, "liveliness", RUBY_METHOD_FUNC(q_liveliness), -1);
  rb_define_method(q, "deadline", RUBY_METHOD_FUNC(q_deadline), -1);
  rb_define_method(q, "lifespan", RUBY_METHOD_FUNC(q_lifespan), -1);
  rb_define_method(q, "liveliness_lease_duration", RUBY_METHOD_FUNC(q_liveliness_lease_duration), -1);
  rb_define_method(q, "avoid_ros_namespace_conventions",
                   RUBY_METHOD_FUNC(q_avoid_ros_namespace_conventions), -1);
  rb_define_method(q, "==", RUBY_METHOD_FUNC(q_equal), 1);
  rb_define_module_function(mRbROS2, "native_qos_check_compatible",
                            RUBY_METHOD_FUNC(m_qos_check_compatible), 2);

  VALUE qoo = QOO::define("QosOverridingOptions");
  rb_define_private_method(qoo, "native_initialize", RUBY_METHOD_FUNC(qoo_initialize), 3);
  rb_define_singleton_method(qoo, "native_with_default_policies",
                             RUBY_METHOD_FUNC(qoo_with_default_policies), 2);
  rb_define_method(qoo, "id", RUBY_METHOD_FUNC(qoo_id), 0);
  rb_define_method(qoo, "policy_kinds", RUBY_METHOD_FUNC(qoo_policy_kinds), 0);
  rb_define_method(qoo, "validation_callback", RUBY_METHOD_FUNC(qoo_validation_callback), 0);
  rb_define_module_function(mRbROS2, "qos_policy_kind_to_cstr", RUBY_METHOD_FUNC(m_qos_policy_kind_to_cstr), 1);
}

}  // namespace rbros2
