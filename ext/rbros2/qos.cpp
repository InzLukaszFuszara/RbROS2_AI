// rclcpp::QoS, predefined QoS profiles and rclcpp::qos_check_compatible.
#include "rbros2.hpp"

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
}

}  // namespace rbros2
