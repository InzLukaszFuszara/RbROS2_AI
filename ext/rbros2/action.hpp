// Shared declarations of the rclcpp_action bindings (action*.cpp).
#pragma once

#include "rbros2.hpp"

#include <iterator>

#include <rclcpp_action/qos.hpp>
#include <rclcpp_action/rclcpp_action.hpp>

// rclcpp_action::GenericClient appeared in Jazzy's rclcpp_action 28.1.18;
// older installs (the Windows binaries) use a copy (extconf.rb decides).
#ifdef RBROS2_COMPAT_GENERIC_CLIENT
#include "generic_client_compat.hpp"
#else
#include <rclcpp_action/create_generic_client.hpp>
#endif

namespace rbros2
{

#ifdef RBROS2_COMPAT_GENERIC_CLIENT
namespace generic_client = rbros2::compat;
#else
namespace generic_client = ::rclcpp_action;
#endif


// Runtime type support of an action type (pkg/action/Name): the action type
// support handle and the introspection types of its messages.
struct ActionType
{
  std::string name;
  std::shared_ptr<rcpputils::SharedLibrary> library;
  const rosidl_action_type_support_t * type_support{};
  std::shared_ptr<MessageType> goal;
  std::shared_ptr<MessageType> result;
  std::shared_ptr<MessageType> feedback;
  std::shared_ptr<MessageType> send_goal_request;
  std::shared_ptr<MessageType> send_goal_response;
  std::shared_ptr<MessageType> get_result_request;
  std::shared_ptr<MessageType> get_result_response;
  std::shared_ptr<MessageType> feedback_message;
  // Member offsets in the protocol messages.
  size_t send_goal_goal_id{};
  size_t send_goal_goal{};
  size_t send_goal_accepted{};
  size_t get_result_goal_id{};
  size_t get_result_status{};
  size_t get_result_result{};
  size_t feedback_goal_id{};
  size_t feedback_feedback{};
};

// RbROS2::Action module.
extern VALUE mAction;

VALUE goal_id_to_rb(const rclcpp_action::GoalUUID & goal_id);
rclcpp_action::GoalUUID goal_id_from_rb(VALUE goal_id);

// Byte offset of the member `name` of a message type.
size_t member_offset(const MessageMembers * members, const char * name);

// Node interfaces of a create_server / create_client call.
struct ActionNode
{
  rclcpp::node_interfaces::NodeBaseInterface::SharedPtr base;
  rclcpp::node_interfaces::NodeClockInterface::SharedPtr clock;
  rclcpp::node_interfaces::NodeGraphInterface::SharedPtr graph;
  rclcpp::node_interfaces::NodeLoggingInterface::SharedPtr logging;
  rclcpp::node_interfaces::NodeWaitablesInterface::SharedPtr waitables;
};

// Interfaces from a Ruby array [base, clock_or_graph, logging, waitables].
ActionNode to_action_node(VALUE interfaces, bool graph);

// Opaque result of Waitable::take_data (RbROS2::Action::WaitableData).
VALUE wrap_waitable_data(std::shared_ptr<void> data);
std::shared_ptr<void> waitable_data(VALUE data);

// The rclcpp::Waitable API of ServerBase / ClientBase bound on a Ruby class.
// Traits: `waitable(VALUE)` returns the waitable; `kEntities` names the
// EntityType values in order.
template<class Traits>
struct WaitableMethods
{
  static VALUE entity_to_rb(int entity)
  {
    if (entity < 0 || static_cast<size_t>(entity) >= std::size(Traits::kEntities)) {return Qnil;}
    return ID2SYM(rb_intern(Traits::kEntities[entity]));
  }

  static size_t entity_from_rb(VALUE sym)
  {
    if (SYMBOL_P(sym)) {
      for (size_t i = 0; i < std::size(Traits::kEntities); ++i) {
        if (rb_sym2id(sym) == rb_intern(Traits::kEntities[i])) {return i;}
      }
    }
    rb_raise(rb_eArgError, "unknown entity type: %" PRIsVALUE, rb_inspect(sym));
  }

#define RBROS2_READY_COUNT(what) \
  static VALUE what(VALUE self) \
  { \
    auto w = Traits::waitable(self); \
    return SIZET2NUM(guard([&] {return w->get_ ## what();})); \
  }
  RBROS2_READY_COUNT(number_of_ready_subscriptions)
  RBROS2_READY_COUNT(number_of_ready_timers)
  RBROS2_READY_COUNT(number_of_ready_clients)
  RBROS2_READY_COUNT(number_of_ready_services)
  RBROS2_READY_COUNT(number_of_ready_guard_conditions)
#undef RBROS2_READY_COUNT

  static VALUE take_data(VALUE self)
  {
    auto w = Traits::waitable(self);
    return wrap_waitable_data(guard([&] {return w->take_data();}));
  }

  static VALUE take_data_by_entity_id(VALUE self, VALUE entity)
  {
    auto w = Traits::waitable(self);
    auto id = entity_from_rb(entity);
    return wrap_waitable_data(guard([&] {return w->take_data_by_entity_id(id);}));
  }

  static VALUE execute(VALUE self, VALUE data)
  {
    auto w = Traits::waitable(self);
    const std::shared_ptr<void> d = waitable_data(data);
    guard([&] {w->execute(d);});
    return Qnil;
  }

  // set_on_ready_callback / clear_on_ready_callback (callback nil); the proc
  // runs asynchronously on the dispatcher thread, as rmw listener callbacks.
  static VALUE on_ready(VALUE self, VALUE callback)
  {
    auto w = Traits::waitable(self);
    if (NIL_P(callback)) {
      guard([&] {w->clear_on_ready_callback();});
      return Qnil;
    }
    auto cb = make_callback(callback);
    std::function<void(size_t, int)> fn = [cb](size_t count, int entity) {
        post_to_ruby([cb, count, entity] {
            (*cb)([count, entity] {
              return rb_assoc_new(SIZET2NUM(count), entity_to_rb(entity));
            });
          });
      };
    guard([&] {w->set_on_ready_callback(fn);});
    return Qnil;
  }

  static void define(VALUE k)
  {
    rb_define_method(k, "number_of_ready_subscriptions", RUBY_METHOD_FUNC(number_of_ready_subscriptions), 0);
    rb_define_method(k, "number_of_ready_timers", RUBY_METHOD_FUNC(number_of_ready_timers), 0);
    rb_define_method(k, "number_of_ready_clients", RUBY_METHOD_FUNC(number_of_ready_clients), 0);
    rb_define_method(k, "number_of_ready_services", RUBY_METHOD_FUNC(number_of_ready_services), 0);
    rb_define_method(k, "number_of_ready_guard_conditions",
                     RUBY_METHOD_FUNC(number_of_ready_guard_conditions), 0);
    rb_define_method(k, "take_data", RUBY_METHOD_FUNC(take_data), 0);
    rb_define_method(k, "take_data_by_entity_id", RUBY_METHOD_FUNC(take_data_by_entity_id), 1);
    rb_define_method(k, "execute", RUBY_METHOD_FUNC(execute), 1);
    rb_define_private_method(k, "native_on_ready", RUBY_METHOD_FUNC(on_ready), 1);
  }
};

void init_action();
void init_action_server();
void init_action_client();

}  // namespace rbros2
