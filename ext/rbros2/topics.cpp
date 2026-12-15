// Publishers and subscriptions: Node::create_publisher/create_subscription,
// rclcpp::PublisherBase, rclcpp::SubscriptionBase and their options.
// Messages of runtime-loaded types travel in serialized (CDR) form through
// rclcpp::GenericPublisher / rclcpp::GenericSubscription.
#include "rbros2.hpp"

#include <cstring>

#include <rclcpp/detail/qos_parameters.hpp>
#include <rclcpp/detail/resolve_enable_topic_statistics.hpp>
#include <rclcpp/topic_statistics/subscription_topic_statistics.hpp>
#include <statistics_msgs/msg/metrics_message.hpp>

namespace rbros2
{
namespace
{

using Q = Wrap<rclcpp::QoS>;
using PO = Wrap<rclcpp::PublisherOptions>;
using SO = Wrap<rclcpp::SubscriptionOptions>;
using P = Wrap<rclcpp::GenericPublisher>;
using S = Wrap<rclcpp::SubscriptionBase>;
using TSO = Wrap<rclcpp::SubscriptionOptionsBase::TopicStatisticsOptions>;
using CFO = Wrap<rclcpp::ContentFilterOptions>;
using NFE = Wrap<rclcpp::NetworkFlowEndpoint>;
using D = Wrap<rclcpp::Duration>;

const EnumName<rclcpp::IntraProcessSetting> kIntraProcess[] = {
  {"enable", rclcpp::IntraProcessSetting::Enable},
  {"disable", rclcpp::IntraProcessSetting::Disable},
  {"node_default", rclcpp::IntraProcessSetting::NodeDefault}};

// Options (shared accessors for PublisherOptions and SubscriptionOptions)

template<class W>
VALUE opt_initialize(VALUE self)
{
  W::ptr(self) = std::make_shared<std::remove_reference_t<decltype(W::ref(self))>>();
  return self;
}

template<class W>
VALUE opt_use_default_callbacks(VALUE self) {return to_rb(W::ref(self).use_default_callbacks);}

template<class W>
VALUE opt_set_use_default_callbacks(VALUE self, VALUE value)
{
  W::ref(self).use_default_callbacks = RTEST(value);
  return value;
}

template<class W>
VALUE opt_use_intra_process_comm(VALUE self)
{
  return to_sym(kIntraProcess, W::ref(self).use_intra_process_comm);
}

template<class W>
VALUE opt_set_use_intra_process_comm(VALUE self, VALUE value)
{
  W::ref(self).use_intra_process_comm = to_enum(kIntraProcess, value, "intra process setting");
  return value;
}

VALUE so_ignore_local_publications(VALUE self) {return to_rb(SO::ref(self).ignore_local_publications);}

VALUE so_set_ignore_local_publications(VALUE self, VALUE value)
{
  SO::ref(self).ignore_local_publications = RTEST(value);
  return value;
}

// Event callbacks (PublisherEventCallbacks / SubscriptionEventCallbacks);
// statuses are passed to Ruby as Hashes.

VALUE sym(const char * name) {return ID2SYM(rb_intern(name));}

VALUE counts(size_t n, std::initializer_list<std::pair<const char *, int64_t>> fields)
{
  VALUE hash = rb_hash_new();
  for (const auto & [name, value] : fields) {rb_hash_aset(hash, sym(name), LL2NUM(value));}
  (void)n;
  return hash;
}

const EnumName<rmw_qos_policy_kind_t> kPolicyKinds[] = {
  {"invalid", RMW_QOS_POLICY_INVALID}, {"durability", RMW_QOS_POLICY_DURABILITY},
  {"deadline", RMW_QOS_POLICY_DEADLINE}, {"liveliness", RMW_QOS_POLICY_LIVELINESS},
  {"reliability", RMW_QOS_POLICY_RELIABILITY}, {"history", RMW_QOS_POLICY_HISTORY},
  {"lifespan", RMW_QOS_POLICY_LIFESPAN}, {"depth", RMW_QOS_POLICY_DEPTH},
  {"liveliness_lease_duration", RMW_QOS_POLICY_LIVELINESS_LEASE_DURATION},
  {"avoid_ros_namespace_conventions", RMW_QOS_POLICY_AVOID_ROS_NAMESPACE_CONVENTIONS}};

VALUE status_to_rb(const rmw_requested_deadline_missed_status_t & s)
{
  return counts(2, {{"total_count", s.total_count}, {"total_count_change", s.total_count_change}});
}

VALUE status_to_rb(const rmw_offered_deadline_missed_status_t & s)
{
  return counts(2, {{"total_count", s.total_count}, {"total_count_change", s.total_count_change}});
}

VALUE status_to_rb(const rmw_liveliness_lost_status_t & s)
{
  return counts(2, {{"total_count", s.total_count}, {"total_count_change", s.total_count_change}});
}

VALUE status_to_rb(const rmw_message_lost_status_t & s)
{
  return counts(2, {{"total_count", static_cast<int64_t>(s.total_count)},
      {"total_count_change", static_cast<int64_t>(s.total_count_change)}});
}

VALUE status_to_rb(const rmw_incompatible_type_status_t & s)
{
  return counts(2, {{"total_count", s.total_count}, {"total_count_change", s.total_count_change}});
}

VALUE status_to_rb(const rmw_liveliness_changed_status_t & s)
{
  return counts(4, {{"alive_count", s.alive_count}, {"not_alive_count", s.not_alive_count},
      {"alive_count_change", s.alive_count_change}, {"not_alive_count_change", s.not_alive_count_change}});
}

VALUE status_to_rb(const rmw_matched_status_t & s)
{
  return counts(4, {{"total_count", static_cast<int64_t>(s.total_count)},
      {"total_count_change", static_cast<int64_t>(s.total_count_change)},
      {"current_count", static_cast<int64_t>(s.current_count)},
      {"current_count_change", s.current_count_change}});
}

VALUE status_to_rb(const rmw_qos_incompatible_event_status_t & s)
{
  VALUE hash = counts(2, {{"total_count", s.total_count}, {"total_count_change", s.total_count_change}});
  rb_hash_aset(hash, sym("last_policy_kind"), to_sym(kPolicyKinds, s.last_policy_kind));
  return hash;
}

template<class Info>
struct EventFn
{
  CallbackPtr callback;
  void operator()(Info & info) const {(*callback)([&] {return status_to_rb(info);});}
};

template<class Info>
void set_event(std::function<void(Info &)> & field, VALUE hash, const char * key)
{
  VALUE proc = rb_hash_lookup(hash, sym(key));
  field = NIL_P(proc) ? nullptr : std::function<void(Info &)>(EventFn<Info>{make_callback(proc)});
}

template<class Info>
void get_event(const std::function<void(Info &)> & field, VALUE hash, const char * key)
{
  if (const auto * f = field.template target<EventFn<Info>>()) {
    rb_hash_aset(hash, sym(key), f->callback->proc());
  }
}

template<class E>
void event_fields(E & e, VALUE hash, bool set)
{
  auto each = [&](auto & field, const char * key) {
      set ? set_event(field, hash, key) : get_event(field, hash, key);
    };
  each(e.deadline_callback, "deadline");
  each(e.liveliness_callback, "liveliness");
  each(e.incompatible_qos_callback, "incompatible_qos");
  each(e.incompatible_type_callback, "incompatible_type");
  each(e.matched_callback, "matched");
  if constexpr (std::is_same_v<E, rclcpp::SubscriptionEventCallbacks>) {
    each(e.message_lost_callback, "message_lost");
  }
}

template<class W>
VALUE opt_event_callbacks(VALUE self)
{
  VALUE hash = rb_hash_new();
  event_fields(W::ref(self).event_callbacks, hash, false);
  return hash;
}

template<class W>
VALUE opt_set_event_callbacks(VALUE self, VALUE hash)
{
  Check_Type(hash, T_HASH);
  event_fields(W::ref(self).event_callbacks, hash, true);
  return hash;
}

const EnumName<rmw_unique_network_flow_endpoints_requirement_t> kFlowRequirements[] = {
  {"not_required", RMW_UNIQUE_NETWORK_FLOW_ENDPOINTS_NOT_REQUIRED},
  {"strictly_required", RMW_UNIQUE_NETWORK_FLOW_ENDPOINTS_STRICTLY_REQUIRED},
  {"optionally_required", RMW_UNIQUE_NETWORK_FLOW_ENDPOINTS_OPTIONALLY_REQUIRED},
  {"system_default", RMW_UNIQUE_NETWORK_FLOW_ENDPOINTS_SYSTEM_DEFAULT}};

template<class W>
VALUE opt_require_unique_network_flow_endpoints(VALUE self)
{
  return to_sym(kFlowRequirements, W::ref(self).require_unique_network_flow_endpoints);
}

template<class W>
VALUE opt_set_require_unique_network_flow_endpoints(VALUE self, VALUE value)
{
  W::ref(self).require_unique_network_flow_endpoints =
    to_enum(kFlowRequirements, value, "network flow endpoints requirement");
  return value;
}

// TopicStatisticsOptions / ContentFilterOptions (SubscriptionOptions members)

const EnumName<rclcpp::TopicStatisticsState> kStatsStates[] = {
  {"enable", rclcpp::TopicStatisticsState::Enable},
  {"disable", rclcpp::TopicStatisticsState::Disable},
  {"node_default", rclcpp::TopicStatisticsState::NodeDefault}};

VALUE tso_initialize(VALUE self)
{
  TSO::ptr(self) = std::make_shared<rclcpp::SubscriptionOptionsBase::TopicStatisticsOptions>();
  return self;
}

VALUE tso_state(VALUE self) {return to_sym(kStatsStates, TSO::ref(self).state);}

VALUE tso_set_state(VALUE self, VALUE value)
{
  TSO::ref(self).state = to_enum(kStatsStates, value, "topic statistics state");
  return value;
}

VALUE tso_publish_topic(VALUE self) {return to_rb(TSO::ref(self).publish_topic);}

VALUE tso_set_publish_topic(VALUE self, VALUE value)
{
  TSO::ref(self).publish_topic = to_str(value);
  return value;
}

VALUE tso_publish_period(VALUE self) {return D::wrap(rclcpp::Duration(TSO::ref(self).publish_period));}

VALUE tso_set_publish_period(VALUE self, VALUE value)
{
  TSO::ref(self).publish_period =
    std::chrono::duration_cast<std::chrono::milliseconds>(to_nanoseconds(value));
  return value;
}

VALUE tso_qos(VALUE self) {return Q::wrap(TSO::ref(self).qos);}

VALUE tso_set_qos(VALUE self, VALUE value)
{
  TSO::ref(self).qos = Q::ref(value);
  return value;
}

VALUE cfo_initialize(VALUE self)
{
  CFO::ptr(self) = std::make_shared<rclcpp::ContentFilterOptions>();
  return self;
}

VALUE cfo_filter_expression(VALUE self) {return to_rb(CFO::ref(self).filter_expression);}

VALUE cfo_set_filter_expression(VALUE self, VALUE value)
{
  CFO::ref(self).filter_expression = to_str(value);
  return value;
}

VALUE cfo_expression_parameters(VALUE self) {return to_rb(CFO::ref(self).expression_parameters);}

VALUE cfo_set_expression_parameters(VALUE self, VALUE value)
{
  CFO::ref(self).expression_parameters = to_strings(value);
  return value;
}

// The member objects share the options' memory (changes apply to them).
VALUE so_topic_stats_options(VALUE self)
{
  auto & o = SO::ptr(self);
  if (!o) {rb_raise(eError, "uninitialized options");}
  return TSO::wrap(std::shared_ptr<rclcpp::SubscriptionOptionsBase::TopicStatisticsOptions>(
             o, &o->topic_stats_options));
}

VALUE so_set_topic_stats_options(VALUE self, VALUE value)
{
  SO::ref(self).topic_stats_options = TSO::ref(value);
  return value;
}

VALUE so_content_filter_options(VALUE self)
{
  auto & o = SO::ptr(self);
  if (!o) {rb_raise(eError, "uninitialized options");}
  return CFO::wrap(std::shared_ptr<rclcpp::ContentFilterOptions>(o, &o->content_filter_options));
}

VALUE so_set_content_filter_options(VALUE self, VALUE value)
{
  SO::ref(self).content_filter_options = CFO::ref(value);
  return value;
}

template<class W>
VALUE opt_callback_group(VALUE self)
{
  auto & g = W::ref(self).callback_group;
  return g ? Wrap<rclcpp::CallbackGroup>::wrap(g) : Qnil;
}

template<class W>
VALUE opt_set_callback_group(VALUE self, VALUE group)
{
  W::ref(self).callback_group = to_callback_group(group);
  return group;
}

// The member object shares the options' memory.
template<class W>
VALUE opt_qos_overriding_options(VALUE self)
{
  auto & o = W::ptr(self);
  if (!o) {rb_raise(eError, "uninitialized options");}
  return Wrap<rclcpp::QosOverridingOptions>::wrap(
    std::shared_ptr<rclcpp::QosOverridingOptions>(o, &o->qos_overriding_options));
}

template<class W>
VALUE opt_set_qos_overriding_options(VALUE self, VALUE value)
{
  W::ref(self).qos_overriding_options = Wrap<rclcpp::QosOverridingOptions>::ref(value);
  return value;
}

template<class W>
void define_options(VALUE klass)
{
  rb_define_method(klass, "qos_overriding_options", RUBY_METHOD_FUNC(opt_qos_overriding_options<W>), 0);
  rb_define_method(klass, "qos_overriding_options=",
                   RUBY_METHOD_FUNC(opt_set_qos_overriding_options<W>), 1);
  rb_define_method(klass, "require_unique_network_flow_endpoints",
                   RUBY_METHOD_FUNC(opt_require_unique_network_flow_endpoints<W>), 0);
  rb_define_method(klass, "require_unique_network_flow_endpoints=",
                   RUBY_METHOD_FUNC(opt_set_require_unique_network_flow_endpoints<W>), 1);
  rb_define_method(klass, "event_callbacks", RUBY_METHOD_FUNC(opt_event_callbacks<W>), 0);
  rb_define_method(klass, "event_callbacks=", RUBY_METHOD_FUNC(opt_set_event_callbacks<W>), 1);
  rb_define_method(klass, "callback_group", RUBY_METHOD_FUNC(opt_callback_group<W>), 0);
  rb_define_method(klass, "callback_group=", RUBY_METHOD_FUNC(opt_set_callback_group<W>), 1);
  rb_define_method(klass, "initialize", RUBY_METHOD_FUNC(opt_initialize<W>), 0);
  rb_define_method(klass, "use_default_callbacks?", RUBY_METHOD_FUNC(opt_use_default_callbacks<W>), 0);
  rb_define_method(klass, "use_default_callbacks=",
                   RUBY_METHOD_FUNC(opt_set_use_default_callbacks<W>), 1);
  rb_define_method(klass, "use_intra_process_comm", RUBY_METHOD_FUNC(opt_use_intra_process_comm<W>), 0);
  rb_define_method(klass, "use_intra_process_comm=",
                   RUBY_METHOD_FUNC(opt_set_use_intra_process_comm<W>), 1);
}

// Node factories

// QoS after parameter overrides, as rclcpp::create_publisher /
// rclcpp::create_subscription compute it (declares the qos_overrides.*
// parameters; Node::create_generic_* do not).
template<class Traits, class Options>
rclcpp::QoS actual_qos(
  rclcpp::node_interfaces::NodeParametersInterface::SharedPtr parameters,
  rclcpp::node_interfaces::NodeTopicsInterface::SharedPtr topics,
  const std::string & topic, const rclcpp::QoS & qos, const Options & o)
{
  if (o.qos_overriding_options.get_policy_kinds().empty()) {return qos;}
  return rclcpp::detail::declare_qos_parameters(
    o.qos_overriding_options, parameters, topics->resolve_topic_name(topic), qos, Traits{});
}

template<class Traits, class NodeT, class Options>
rclcpp::QoS actual_qos(
  NodeT & node, const std::string & topic, const rclcpp::QoS & qos, const Options & o)
{
  return actual_qos<Traits>(
    node.get_node_parameters_interface(), node.get_node_topics_interface(), topic, qos, o);
}

}  // namespace

rclcpp::QoS publisher_qos(
  rclcpp::node_interfaces::NodeParametersInterface::SharedPtr parameters,
  rclcpp::node_interfaces::NodeTopicsInterface::SharedPtr topics,
  const std::string & topic, const rclcpp::QoS & qos, const rclcpp::PublisherOptions & options)
{
  return actual_qos<rclcpp::detail::PublisherQosParametersTraits>(
    std::move(parameters), std::move(topics), topic, qos, options);
}

namespace
{

VALUE n_create_publisher(VALUE self, VALUE msg_class, VALUE type, VALUE topic, VALUE qos, VALUE options)
{
  auto t = to_str(type);
  auto name = to_str(topic);
  const auto & q = Q::ref(qos);
  auto o = NIL_P(options) ? rclcpp::PublisherOptions() : PO::ref(options);
  VALUE publisher = with_node(self, [&](const auto & node) {
        return P::wrap(guard([&] {
            auto actual = actual_qos<rclcpp::detail::PublisherQosParametersTraits>(*node, name, q, o);
            return node->create_generic_publisher(name, t, actual, o);
          }));
      });
  rb_ivar_set(publisher, rb_intern("@message_type"), msg_class);
  return publisher;
}

// Topic statistics of a subscription, as rclcpp::create_subscription sets
// them up (nullptr when disabled).
template<class NodeT>
std::shared_ptr<rclcpp::topic_statistics::SubscriptionTopicStatistics> topic_statistics(
  NodeT & node, const rclcpp::SubscriptionOptions & o)
{
  if (!rclcpp::detail::resolve_enable_topic_statistics(o, *node.get_node_base_interface())) {
    return nullptr;
  }
  const auto & opts = o.topic_stats_options;
  if (opts.publish_period <= std::chrono::milliseconds(0)) {
    throw std::invalid_argument(
            "topic_stats_options.publish_period must be greater than 0, specified value of " +
            std::to_string(opts.publish_period.count()) + " ms");
  }
  // A plain rclcpp::Publisher also for a LifecycleNode, as in rclcpp.
  auto parameters = node.get_node_parameters_interface();
  auto topics = node.get_node_topics_interface();
  auto publisher = rclcpp::create_publisher<statistics_msgs::msg::MetricsMessage>(
    parameters, topics, opts.publish_topic, opts.qos);
  auto stats = std::make_shared<rclcpp::topic_statistics::SubscriptionTopicStatistics>(
    node.get_name(), publisher);
  std::weak_ptr<rclcpp::topic_statistics::SubscriptionTopicStatistics> weak(stats);
  auto timer = rclcpp::create_wall_timer(
    std::chrono::duration_cast<std::chrono::nanoseconds>(opts.publish_period), [weak] {
      if (auto s = weak.lock()) {s->publish_message_and_reset_measurements();}
    }, o.callback_group, node.get_node_base_interface().get(), node.get_node_timers_interface().get());
  stats->set_publisher_timer(timer);
  return stats;
}

// Generic subscription delivering [bytes or SerializedMessage, MessageInfo or nil].
rclcpp::SubscriptionBase::SharedPtr create_subscription(
  VALUE self, VALUE type, VALUE topic, VALUE qos, VALUE options, VALUE callback, bool serialized,
  bool with_info)
{
  auto t = to_str(type);
  auto name = to_str(topic);
  const auto & q = Q::ref(qos);
  auto o = NIL_P(options) ? rclcpp::SubscriptionOptions() : SO::ref(options);
  auto cb = make_callback(callback);
  return with_node(self, [&](const auto & n) {
             auto & node = *n;
             return guard([&]() -> rclcpp::SubscriptionBase::SharedPtr {
                 auto actual = serialized ? q :
                 actual_qos<rclcpp::detail::SubscriptionQosParametersTraits>(node, name, q, o);
                 auto stats = topic_statistics(node, o);
                 // rclcpp::create_generic_subscription, as Node::create_generic_subscription.
                 return rclcpp::create_generic_subscription(
                   node.get_node_topics_interface(), name, t, actual, [cb, serialized, with_info, stats](
                     std::shared_ptr<const rclcpp::SerializedMessage> m, const rclcpp::MessageInfo & info) {
                     if (stats) {
                       auto now = std::chrono::time_point_cast<std::chrono::nanoseconds>(
                         std::chrono::system_clock::now());
                       stats->handle_message(info.get_rmw_message_info(),
                       rclcpp::Time(now.time_since_epoch().count()));
                     }
                     (*cb)([&] {
                       return rb_assoc_new(serialized ? to_rb(*m) : bytes_to_rb(*m),
                       with_info ? to_rb(info) : Qnil);
                     });
                   }, o);
               });
           });
}

VALUE n_create_subscription_with(
  VALUE self, VALUE msg_class, VALUE type, VALUE topic, VALUE qos, VALUE options, VALUE callback,
  VALUE with_info)
{
  VALUE subscription = S::wrap(
    create_subscription(self, type, topic, qos, options, callback, false, RTEST(with_info)));
  rb_ivar_set(subscription, rb_intern("@message_type"), msg_class);
  return subscription;
}

VALUE n_create_generic_subscription(
  VALUE self, VALUE klass, VALUE topic, VALUE type, VALUE qos, VALUE options, VALUE callback,
  VALUE with_info)
{
  auto sub = create_subscription(self, type, topic, qos, options, callback, true, RTEST(with_info));
  VALUE v = S::alloc(klass);
  S::ptr(v) = sub;
  return v;
}

VALUE n_create_generic_publisher(
  VALUE self, VALUE klass, VALUE topic, VALUE type, VALUE qos, VALUE options)
{
  auto t = to_str(type);
  auto name = to_str(topic);
  const auto & q = Q::ref(qos);
  auto o = NIL_P(options) ? rclcpp::PublisherOptions() : PO::ref(options);
  auto p = with_node(self, [&](const auto & node) {
        return guard([&] {return node->create_generic_publisher(name, t, q, o);});
      });
  VALUE v = P::alloc(klass);
  P::ptr(v) = p;
  return v;
}

// Publisher

VALUE p_publish(VALUE self, VALUE bytes)
{
  auto & p = P::ref(self);
  auto message = to_serialized_message(bytes);
  guard([&] {p.publish(message);});
  return Qnil;
}

VALUE p_publish_as_loaned_msg(VALUE self, VALUE bytes)
{
  auto & p = P::ref(self);
  auto message = to_serialized_message(bytes);
  guard([&] {p.publish_as_loaned_msg(message);});
  return Qnil;
}

VALUE p_can_loan_messages(VALUE self) {return to_rb(P::ref(self).can_loan_messages());}

// A message loaned by the middleware (rcl_borrow_loaned_message); returned
// to the publisher unless published.
struct Loan
{
  std::shared_ptr<rclcpp::GenericPublisher> publisher;
  std::shared_ptr<MessageType> type;
  void * message = nullptr;

  ~Loan()
  {
    if (message) {
      if (rcl_return_loaned_message_from_publisher(
          publisher->get_publisher_handle().get(), message) != RCL_RET_OK)
      {
        RCLCPP_ERROR(rclcpp::get_logger("rclcpp"), "rcl_deallocate_loaned_message failed: %s",
          rcl_get_error_string().str);
        rcl_reset_error();
      }
    }
  }
};

using L = Wrap<Loan>;

VALUE p_borrow_loaned_message(VALUE self, VALUE message_type)
{
  auto p = P::ptr(self);
  auto t = Wrap<MessageType>::ptr(message_type);
  return L::wrap(guard([&] {
      auto loan = std::make_shared<Loan>();
      loan->publisher = p;
      loan->type = t;
      if (rcl_borrow_loaned_message(
          p->get_publisher_handle().get(), t->type_support, &loan->message) != RCL_RET_OK)
      {
        rcl_reset_error();
        throw std::runtime_error("failed to borrow loaned message");
      }
      return loan;
    }));
}

VALUE l_publish(VALUE self, VALUE values)
{
  auto & loan = L::ref(self);
  if (!loan.message) {rb_raise(eError, "loaned message is no longer valid");}
  message_from_hash(loan.type->members, loan.message, values);
  guard([&] {
      void * message = loan.message;
      loan.message = nullptr;
      if (rcl_publish_loaned_message(loan.publisher->get_publisher_handle().get(), message, nullptr) !=
      RCL_RET_OK)
      {
        rcl_reset_error();
        throw std::runtime_error("failed to publish loaned message");
      }
    });
  return Qnil;
}

VALUE l_to_h(VALUE self)
{
  auto & loan = L::ref(self);
  if (!loan.message) {rb_raise(eError, "loaned message is no longer valid");}
  return message_to_hash(loan.type->members, loan.message);
}

VALUE l_return(VALUE self)
{
  auto & loan = L::ref(self);
  void * message = loan.message;
  loan.message = nullptr;
  if (message) {
    guard([&] {
        if (rcl_return_loaned_message_from_publisher(
          loan.publisher->get_publisher_handle().get(), message) != RCL_RET_OK)
        {
          RCLCPP_ERROR(rclcpp::get_logger("rclcpp"), "rcl_deallocate_loaned_message failed: %s",
          rcl_get_error_string().str);
          rcl_reset_error();
        }
      });
  }
  return Qnil;
}

// QoS event "on new" callbacks (rmw listener callbacks, run asynchronously).

const EnumName<rcl_publisher_event_type_t> kPublisherEvents[] = {
  {"deadline", RCL_PUBLISHER_OFFERED_DEADLINE_MISSED},
  {"liveliness", RCL_PUBLISHER_LIVELINESS_LOST},
  {"incompatible_qos", RCL_PUBLISHER_OFFERED_INCOMPATIBLE_QOS},
  {"incompatible_type", RCL_PUBLISHER_INCOMPATIBLE_TYPE},
  {"matched", RCL_PUBLISHER_MATCHED}};

const EnumName<rcl_subscription_event_type_t> kSubscriptionEvents[] = {
  {"deadline", RCL_SUBSCRIPTION_REQUESTED_DEADLINE_MISSED},
  {"liveliness", RCL_SUBSCRIPTION_LIVELINESS_CHANGED},
  {"incompatible_qos", RCL_SUBSCRIPTION_REQUESTED_INCOMPATIBLE_QOS},
  {"message_lost", RCL_SUBSCRIPTION_MESSAGE_LOST},
  {"incompatible_type", RCL_SUBSCRIPTION_INCOMPATIBLE_TYPE},
  {"matched", RCL_SUBSCRIPTION_MATCHED}};

VALUE p_on_new_qos_event(VALUE self, VALUE type, VALUE callback)
{
  auto & p = P::ref(self);
  auto t = to_enum(kPublisherEvents, type, "publisher event type");
  if (NIL_P(callback)) {
    guard([&] {p.clear_on_new_qos_event_callback(t);});
  } else {
    auto cb = async_count_callback(callback);
    guard([&] {p.set_on_new_qos_event_callback(cb, t);});
  }
  return Qnil;
}

VALUE p_topic_name(VALUE self) {return rb_utf8_str_new_cstr(P::ref(self).get_topic_name());}

VALUE p_subscription_count(VALUE self)
{
  auto & p = P::ref(self);
  return SIZET2NUM(guard([&] {return p.get_subscription_count();}));
}

VALUE p_intra_process_subscription_count(VALUE self)
{
  auto & p = P::ref(self);
  return SIZET2NUM(guard([&] {return p.get_intra_process_subscription_count();}));
}

VALUE p_actual_qos(VALUE self)
{
  auto & p = P::ref(self);
  return Q::wrap(guard([&] {return p.get_actual_qos();}));
}

VALUE p_assert_liveliness(VALUE self)
{
  auto & p = P::ref(self);
  return to_rb(guard([&] {return p.assert_liveliness();}));
}

VALUE p_gid(VALUE self)
{
  const auto & gid = P::ref(self).get_gid();
  VALUE out = rb_ary_new();
  for (auto byte : gid.data) {rb_ary_push(out, UINT2NUM(byte));}
  return out;
}

VALUE p_queue_size(VALUE self) {return SIZET2NUM(P::ref(self).get_queue_size());}

VALUE p_durability_transient_local(VALUE self)
{
  return to_rb(P::ref(self).is_durability_transient_local());
}

VALUE p_wait_for_all_acked(VALUE self, VALUE timeout)
{
  auto p = P::ptr(self);
  auto ms = NIL_P(timeout) ? std::chrono::milliseconds(-1) :
    std::chrono::duration_cast<std::chrono::milliseconds>(to_nanoseconds(timeout));
  return to_rb(guard([&] {
      return without_gvl([&] {return p->wait_for_all_acked(ms);}, RUBY_UBF_IO, nullptr);
    }));
}

// Subscription

VALUE s_topic_name(VALUE self) {return rb_utf8_str_new_cstr(S::ref(self).get_topic_name());}

VALUE s_actual_qos(VALUE self)
{
  auto & s = S::ref(self);
  return Q::wrap(guard([&] {return s.get_actual_qos();}));
}

VALUE s_on_new_qos_event(VALUE self, VALUE type, VALUE callback)
{
  auto & s = S::ref(self);
  auto t = to_enum(kSubscriptionEvents, type, "subscription event type");
  if (NIL_P(callback)) {
    guard([&] {s.clear_on_new_qos_event_callback(t);});
  } else {
    auto cb = async_count_callback(callback);
    guard([&] {s.set_on_new_qos_event_callback(cb, t);});
  }
  return Qnil;
}

VALUE s_on_new_message(VALUE self, VALUE callback)
{
  auto & s = S::ref(self);
  if (NIL_P(callback)) {
    guard([&] {s.clear_on_new_message_callback();});
  } else {
    auto cb = async_count_callback(callback);
    guard([&] {s.set_on_new_message_callback(cb);});
  }
  return Qnil;
}

// Takes a message: [SerializedMessage or bytes, MessageInfo] or nil.
template<bool Serialized>
VALUE s_take(VALUE self)
{
  auto & s = S::ref(self);
  rclcpp::SerializedMessage message;
  rclcpp::MessageInfo info;
  if (!guard([&] {return s.take_serialized(message, info);})) {return Qnil;}
  return rb_assoc_new(Serialized ? to_rb(message) : bytes_to_rb(message), to_rb(info));
}

VALUE s_set_content_filter(VALUE self, VALUE expression, VALUE parameters)
{
  auto & s = S::ref(self);
  auto e = to_str(expression);
  auto p = to_strings(parameters);
  guard([&] {s.set_content_filter(e, p);});
  return Qnil;
}

VALUE s_content_filter(VALUE self)
{
  auto & s = S::ref(self);
  return CFO::wrap(guard([&] {return s.get_content_filter();}));
}

VALUE s_cft_enabled(VALUE self)
{
  auto & s = S::ref(self);
  return to_rb(guard([&] {return s.is_cft_enabled();}));
}

VALUE endpoints_to_rb(const std::vector<rclcpp::NetworkFlowEndpoint> & endpoints)
{
  VALUE out = rb_ary_new();
  for (const auto & e : endpoints) {rb_ary_push(out, NFE::wrap(e));}
  return out;
}

VALUE s_network_flow_endpoints(VALUE self)
{
  auto & s = S::ref(self);
  return endpoints_to_rb(guard([&] {return s.get_network_flow_endpoints();}));
}

VALUE p_network_flow_endpoints(VALUE self)
{
  auto & p = P::ref(self);
  return endpoints_to_rb(guard([&] {return p.get_network_flow_endpoints();}));
}

VALUE nfe_transport_protocol(VALUE self) {return to_rb(NFE::ref(self).transport_protocol());}
VALUE nfe_internet_protocol(VALUE self) {return to_rb(NFE::ref(self).internet_protocol());}
VALUE nfe_transport_port(VALUE self) {return UINT2NUM(NFE::ref(self).transport_port());}
VALUE nfe_flow_label(VALUE self) {return UINT2NUM(NFE::ref(self).flow_label());}
VALUE nfe_dscp(VALUE self) {return UINT2NUM(NFE::ref(self).dscp());}
VALUE nfe_internet_address(VALUE self) {return to_rb(NFE::ref(self).internet_address());}

VALUE nfe_equal(VALUE self, VALUE other)
{
  return to_rb(rb_typeddata_is_kind_of(other, &NFE::type) && NFE::ref(self) == NFE::ref(other));
}

VALUE s_serialized(VALUE self) {return to_rb(S::ref(self).is_serialized());}
VALUE s_can_loan_messages(VALUE self) {return to_rb(S::ref(self).can_loan_messages());}

VALUE s_publisher_count(VALUE self)
{
  auto & s = S::ref(self);
  return SIZET2NUM(guard([&] {return s.get_publisher_count();}));
}

}  // namespace

void init_topics()
{
  VALUE po = PO::define("PublisherOptions");
  define_options<PO>(po);

  VALUE so = SO::define("SubscriptionOptions");
  define_options<SO>(so);
  rb_define_method(so, "ignore_local_publications?", RUBY_METHOD_FUNC(so_ignore_local_publications), 0);
  rb_define_method(so, "ignore_local_publications=",
                   RUBY_METHOD_FUNC(so_set_ignore_local_publications), 1);

  VALUE n = mNodeMethods;
  rb_define_private_method(n, "native_create_publisher", RUBY_METHOD_FUNC(n_create_publisher), 5);
  rb_define_private_method(n, "native_create_subscription",
                           RUBY_METHOD_FUNC(n_create_subscription_with), 7);
  rb_define_private_method(n, "native_create_generic_publisher",
                           RUBY_METHOD_FUNC(n_create_generic_publisher), 5);
  rb_define_private_method(n, "native_create_generic_subscription",
                           RUBY_METHOD_FUNC(n_create_generic_subscription), 7);

  VALUE p = P::define("Publisher");
  rb_undef_alloc_func(p);
  rb_define_private_method(p, "native_publish", RUBY_METHOD_FUNC(p_publish), 1);
  rb_define_private_method(p, "native_publish_as_loaned_msg", RUBY_METHOD_FUNC(p_publish_as_loaned_msg), 1);
  rb_define_method(p, "can_loan_messages?", RUBY_METHOD_FUNC(p_can_loan_messages), 0);
  rb_define_private_method(p, "native_borrow_loaned_message", RUBY_METHOD_FUNC(p_borrow_loaned_message), 1);
  rb_define_private_method(p, "native_on_new_qos_event", RUBY_METHOD_FUNC(p_on_new_qos_event), 2);
  rb_define_method(p, "topic_name", RUBY_METHOD_FUNC(p_topic_name), 0);
  rb_define_method(p, "subscription_count", RUBY_METHOD_FUNC(p_subscription_count), 0);
  rb_define_method(p, "intra_process_subscription_count",
                   RUBY_METHOD_FUNC(p_intra_process_subscription_count), 0);
  rb_define_method(p, "actual_qos", RUBY_METHOD_FUNC(p_actual_qos), 0);
  rb_define_method(p, "assert_liveliness", RUBY_METHOD_FUNC(p_assert_liveliness), 0);
  rb_define_method(p, "gid", RUBY_METHOD_FUNC(p_gid), 0);
  rb_define_method(p, "queue_size", RUBY_METHOD_FUNC(p_queue_size), 0);
  rb_define_method(p, "durability_transient_local?", RUBY_METHOD_FUNC(p_durability_transient_local), 0);
  rb_define_private_method(p, "native_wait_for_all_acked", RUBY_METHOD_FUNC(p_wait_for_all_acked), 1);

  VALUE s = S::define("Subscription");
  rb_undef_alloc_func(s);
  rb_define_method(s, "topic_name", RUBY_METHOD_FUNC(s_topic_name), 0);
  rb_define_method(s, "actual_qos", RUBY_METHOD_FUNC(s_actual_qos), 0);
  rb_define_method(s, "publisher_count", RUBY_METHOD_FUNC(s_publisher_count), 0);
  rb_define_private_method(s, "native_on_new_qos_event", RUBY_METHOD_FUNC(s_on_new_qos_event), 2);
  rb_define_private_method(s, "native_on_new_message", RUBY_METHOD_FUNC(s_on_new_message), 1);
  rb_define_private_method(s, "native_take", RUBY_METHOD_FUNC(s_take<false>), 0);
  rb_define_private_method(s, "native_take_serialized", RUBY_METHOD_FUNC(s_take<true>), 0);
  rb_define_method(s, "serialized?", RUBY_METHOD_FUNC(s_serialized), 0);
  rb_define_private_method(s, "native_set_content_filter", RUBY_METHOD_FUNC(s_set_content_filter), 2);
  rb_define_method(s, "content_filter", RUBY_METHOD_FUNC(s_content_filter), 0);
  rb_define_method(s, "cft_enabled?", RUBY_METHOD_FUNC(s_cft_enabled), 0);
  rb_define_method(s, "network_flow_endpoints", RUBY_METHOD_FUNC(s_network_flow_endpoints), 0);
  rb_define_method(p, "network_flow_endpoints", RUBY_METHOD_FUNC(p_network_flow_endpoints), 0);

  VALUE nfe = NFE::define("NetworkFlowEndpoint");
  rb_undef_alloc_func(nfe);
  rb_define_method(nfe, "transport_protocol", RUBY_METHOD_FUNC(nfe_transport_protocol), 0);
  rb_define_method(nfe, "internet_protocol", RUBY_METHOD_FUNC(nfe_internet_protocol), 0);
  rb_define_method(nfe, "transport_port", RUBY_METHOD_FUNC(nfe_transport_port), 0);
  rb_define_method(nfe, "flow_label", RUBY_METHOD_FUNC(nfe_flow_label), 0);
  rb_define_method(nfe, "dscp", RUBY_METHOD_FUNC(nfe_dscp), 0);
  rb_define_method(nfe, "internet_address", RUBY_METHOD_FUNC(nfe_internet_address), 0);
  rb_define_method(nfe, "==", RUBY_METHOD_FUNC(nfe_equal), 1);

  VALUE tso = TSO::define("TopicStatisticsOptions");
  rb_define_method(tso, "initialize", RUBY_METHOD_FUNC(tso_initialize), 0);
  rb_define_method(tso, "state", RUBY_METHOD_FUNC(tso_state), 0);
  rb_define_method(tso, "state=", RUBY_METHOD_FUNC(tso_set_state), 1);
  rb_define_method(tso, "publish_topic", RUBY_METHOD_FUNC(tso_publish_topic), 0);
  rb_define_method(tso, "publish_topic=", RUBY_METHOD_FUNC(tso_set_publish_topic), 1);
  rb_define_method(tso, "publish_period", RUBY_METHOD_FUNC(tso_publish_period), 0);
  rb_define_method(tso, "publish_period=", RUBY_METHOD_FUNC(tso_set_publish_period), 1);
  rb_define_method(tso, "qos", RUBY_METHOD_FUNC(tso_qos), 0);
  rb_define_method(tso, "qos=", RUBY_METHOD_FUNC(tso_set_qos), 1);

  VALUE cfo = CFO::define("ContentFilterOptions");
  rb_define_method(cfo, "initialize", RUBY_METHOD_FUNC(cfo_initialize), 0);
  rb_define_method(cfo, "filter_expression", RUBY_METHOD_FUNC(cfo_filter_expression), 0);
  rb_define_method(cfo, "filter_expression=", RUBY_METHOD_FUNC(cfo_set_filter_expression), 1);
  rb_define_method(cfo, "expression_parameters", RUBY_METHOD_FUNC(cfo_expression_parameters), 0);
  rb_define_method(cfo, "expression_parameters=", RUBY_METHOD_FUNC(cfo_set_expression_parameters), 1);

  rb_define_method(so, "topic_stats_options", RUBY_METHOD_FUNC(so_topic_stats_options), 0);
  rb_define_method(so, "topic_stats_options=", RUBY_METHOD_FUNC(so_set_topic_stats_options), 1);
  rb_define_method(so, "content_filter_options", RUBY_METHOD_FUNC(so_content_filter_options), 0);
  rb_define_method(so, "content_filter_options=", RUBY_METHOD_FUNC(so_set_content_filter_options), 1);
  rb_define_method(s, "can_loan_messages?", RUBY_METHOD_FUNC(s_can_loan_messages), 0);

  VALUE l = L::define("LoanedMessageHandle");
  rb_undef_alloc_func(l);
  rb_define_method(l, "publish", RUBY_METHOD_FUNC(l_publish), 1);
  rb_define_method(l, "to_h", RUBY_METHOD_FUNC(l_to_h), 0);
  rb_define_method(l, "return_loan", RUBY_METHOD_FUNC(l_return), 0);
}

}  // namespace rbros2
