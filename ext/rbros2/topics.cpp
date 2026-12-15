// Publishers and subscriptions: Node::create_publisher/create_subscription,
// rclcpp::PublisherBase, rclcpp::SubscriptionBase and their options.
// Messages of runtime-loaded types travel in serialized (CDR) form through
// rclcpp::GenericPublisher / rclcpp::GenericSubscription.
#include "rbros2.hpp"

#include <cstring>

namespace rbros2
{
namespace
{

using N = Wrap<rclcpp::Node>;
using Q = Wrap<rclcpp::QoS>;
using PO = Wrap<rclcpp::PublisherOptions>;
using SO = Wrap<rclcpp::SubscriptionOptions>;
using P = Wrap<rclcpp::GenericPublisher>;
using S = Wrap<rclcpp::SubscriptionBase>;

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

template<class W>
void define_options(VALUE klass)
{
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

VALUE n_create_publisher(VALUE self, VALUE msg_class, VALUE type, VALUE topic, VALUE qos, VALUE options)
{
  auto & node = N::ref(self);
  auto t = to_str(type);
  auto name = to_str(topic);
  const auto & q = Q::ref(qos);
  auto o = NIL_P(options) ? rclcpp::PublisherOptions() : PO::ref(options);
  VALUE publisher = P::wrap(guard([&] {return node.create_generic_publisher(name, t, q, o);}));
  rb_ivar_set(publisher, rb_intern("@message_type"), msg_class);
  return publisher;
}

VALUE n_create_subscription(
  VALUE self, VALUE msg_class, VALUE type, VALUE topic, VALUE qos, VALUE options, VALUE callback)
{
  auto & node = N::ref(self);
  auto t = to_str(type);
  auto name = to_str(topic);
  const auto & q = Q::ref(qos);
  auto o = NIL_P(options) ? rclcpp::SubscriptionOptions() : SO::ref(options);
  auto cb = make_callback(callback);
  auto on_message = [cb](std::shared_ptr<const rclcpp::SerializedMessage> message) {
      (*cb)([&] {
          const auto & raw = message->get_rcl_serialized_message();
          return rb_str_new(reinterpret_cast<const char *>(raw.buffer),
                            static_cast<long>(raw.buffer_length));
        });
    };
  VALUE subscription = S::wrap(guard([&] {
      return std::static_pointer_cast<rclcpp::SubscriptionBase>(
        node.create_generic_subscription(name, t, q, on_message, o));
    }));
  rb_ivar_set(subscription, rb_intern("@message_type"), msg_class);
  return subscription;
}

// Publisher

VALUE p_publish(VALUE self, VALUE bytes)
{
  auto & p = P::ref(self);
  StringValue(bytes);
  auto length = static_cast<size_t>(RSTRING_LEN(bytes));
  guard([&] {
      rclcpp::SerializedMessage message(length);
      auto & raw = message.get_rcl_serialized_message();
      std::memcpy(raw.buffer, RSTRING_PTR(bytes), length);
      raw.buffer_length = length;
      p.publish(message);
    });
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

  VALUE n = N::klass;
  rb_define_private_method(n, "native_create_publisher", RUBY_METHOD_FUNC(n_create_publisher), 5);
  rb_define_private_method(n, "native_create_subscription",
                           RUBY_METHOD_FUNC(n_create_subscription), 6);

  VALUE p = P::define("Publisher");
  rb_undef_alloc_func(p);
  rb_define_private_method(p, "native_publish", RUBY_METHOD_FUNC(p_publish), 1);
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
}

}  // namespace rbros2
