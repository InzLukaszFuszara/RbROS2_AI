// rclcpp_action::GenericClient for rclcpp_action < 28.1.18.
//
// GenericClient was backported to ROS 2 Jazzy in rclcpp_action 28.1.18
// (2026-03-25); the last Jazzy binaries for Windows ship 28.1.16. This is a
// copy of the Jazzy sources of https://github.com/ros2/rclcpp (branch jazzy,
// rclcpp_action 28.1.24: generic_client_goal_handle.hpp, generic_client.hpp,
// create_generic_client.hpp and src/generic_client_goal_handle.cpp,
// generic_client.cpp, create_generic_client.cpp) changed only so: namespace
// rbros2::compat instead of rclcpp_action, no RCLCPP_ACTION_PUBLIC (the code
// is compiled into the extension), one header and one source file, and an
// explicit include of node_waitables_interface.hpp. ClientBase, which it
// derives from, is the same since 28.1.16. Compiled only with
// RBROS2_COMPAT_GENERIC_CLIENT (set by extconf.rb).
//
// Copyright 2025 Sony Group Corporation.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
#pragma once

#include <cstdint>
#include <functional>
#include <future>
#include <memory>
#include <mutex>

#include "action_msgs/msg/goal_status.hpp"
#include "rclcpp/macros.hpp"
#include "rclcpp/time.hpp"

#include "rclcpp_action/exceptions.hpp"
#include "rclcpp_action/types.hpp"
#include "rclcpp_action/visibility_control.hpp"

namespace rbros2::compat
{
using namespace ::rclcpp_action;  // NOLINT
// Forward declarations
class GenericClient;

class GenericClientGoalHandle
{
public:
  RCLCPP_SMART_PTR_DEFINITIONS_NOT_COPYABLE(GenericClientGoalHandle)

  /// The possible statuses that an action goal can finish with.
  enum class ResultCode : int8_t
  {
    UNKNOWN = action_msgs::msg::GoalStatus::STATUS_UNKNOWN,
    SUCCEEDED = action_msgs::msg::GoalStatus::STATUS_SUCCEEDED,
    CANCELED = action_msgs::msg::GoalStatus::STATUS_CANCELED,
    ABORTED = action_msgs::msg::GoalStatus::STATUS_ABORTED
  };

  // A wrapper that defines the result of an action
  struct WrappedResult
  {
    /// The unique identifier of the goal
    GoalUUID goal_id;
    /// A status to indicate if the goal was canceled, aborted, or succeeded
    ResultCode code;
    /// User defined fields sent back with an action
    const void * result;
    /// hold shared pointer for result response message.
    std::shared_ptr<void> result_response;
  };

  using FeedbackCallback =
    std::function<void (
        typename GenericClientGoalHandle::SharedPtr,
        const void *)>;
  using ResultCallback = std::function<void (const WrappedResult & result)>;
  virtual
  ~GenericClientGoalHandle();

  /// Get the unique ID for the goal.
  const GoalUUID &
  get_goal_id() const;

  /// Get the time when the goal was accepted.
  rclcpp::Time
  get_goal_stamp() const;

  /// Get the goal status code.
  int8_t
  get_status();

  /// Check if an action client has subscribed to feedback for the goal.
  bool
  is_feedback_aware();

  /// Check if an action client has requested the result for the goal.
  bool
  is_result_aware();

private:
  // The templated Client creates goal handles
  friend class GenericClient;

  GenericClientGoalHandle(
    const GoalInfo & info,
    FeedbackCallback feedback_callback,
    ResultCallback result_callback);

  void
  set_feedback_callback(FeedbackCallback callback);

  void
  set_result_callback(ResultCallback callback);

  void
  call_feedback_callback(
    GenericClientGoalHandle::SharedPtr shared_this,
    const void * feedback_message);

  /// Get a future to the goal result.
  /**
   * This method should not be called if the `ignore_result` flag was set when
   * sending the original goal request (see Client::async_send_goal).
   *
   * `is_result_aware()` can be used to check if it is safe to call this method.
   *
   * \throws exceptions::UnawareGoalHandleError If the the goal handle is unaware of the result.
   * \return A future to the result.
   */
  std::shared_future<WrappedResult>
  async_get_result();

  /// Returns the previous value of awareness
  bool
  set_result_awareness(bool awareness);

  void
  set_status(int8_t status);

  void
  set_result(const WrappedResult & wrapped_result);

  void
  invalidate(const exceptions::UnawareGoalHandleError & ex);

  bool
  is_invalidated() const;

  GoalInfo info_;

  std::exception_ptr invalidate_exception_{nullptr};

  bool is_result_aware_{false};
  std::promise<WrappedResult> result_promise_;
  std::shared_future<WrappedResult> result_future_;

  FeedbackCallback feedback_callback_{nullptr};
  ResultCallback result_callback_{nullptr};
  int8_t status_{GoalStatus::STATUS_ACCEPTED};

  std::recursive_mutex handle_mutex_;
};
}  // namespace rbros2::compat

#include <cstddef>
#include <functional>
#include <future>
#include <map>
#include <memory>
#include <mutex>
#include <string>

#include "action_msgs/srv/cancel_goal.hpp"
#include "action_msgs/msg/goal_info.hpp"
#include "action_msgs/msg/goal_status_array.hpp"

#include "rclcpp_action/client.hpp"
#include "rcpputils/shared_library.hpp"
#include "rosidl_typesupport_introspection_cpp/identifier.hpp"
#include "rosidl_typesupport_introspection_cpp/message_introspection.hpp"

#include "unique_identifier_msgs/msg/uuid.hpp"

namespace rbros2::compat
{
using namespace ::rclcpp_action;  // NOLINT
/// Action Generic Client
/**
 * This class creates an action generic client.
 *
 * To create an instance of an action client use `rclcpp_action::create_generic_client()`.
 */
class GenericClient : public ClientBase
{
public:
  RCLCPP_SMART_PTR_DEFINITIONS_NOT_COPYABLE(GenericClient)

  using Goal = void *;  // Deserialized data pointer of goal
  using GoalRequest = void *;  // Deserialized data pointer of goal request (uuid + Goal)
  using CancelRequest = typename action_msgs::srv::CancelGoal_Request;
  using CancelResponse = typename action_msgs::srv::CancelGoal_Response;
  using WrappedResult = typename GenericClientGoalHandle::WrappedResult;
  using GoalResponseCallback = std::function<void (typename GenericClientGoalHandle::SharedPtr)>;
  using FeedbackCallback = typename GenericClientGoalHandle::FeedbackCallback;
  using ResultCallback = typename GenericClientGoalHandle::ResultCallback;
  using CancelCallback = std::function<void (CancelResponse::SharedPtr)>;

  using IntrospectionMessageMembersPtr =
    const rosidl_typesupport_introspection_cpp::MessageMembers *;

  /// Options for sending a goal.
  /**
   * This struct is used to pass parameters to the function `async_send_goal`.
   */
  struct SendGoalOptions
  {
    SendGoalOptions()
    : goal_response_callback(nullptr),
      feedback_callback(nullptr),
      result_callback(nullptr)
    {
    }

    /// Function called when the goal is accepted or rejected.
    /**
     * Takes a single argument that is a goal handle shared pointer.
     * If the goal is accepted, then the pointer points to a valid goal handle.
     * If the goal is rejected, then pointer has the value `nullptr`.
     */
    GoalResponseCallback goal_response_callback;

    /// Function called whenever feedback is received for the goal.
    FeedbackCallback feedback_callback;

    /// Function called when the result for the goal is received.
    ResultCallback result_callback;
  };

  /// Construct an action generic client.
  /**
   * This constructs an action generic client, but it will not work until it has been added to a
   * node.
   * Use `rclcpp_action::create_generic_client()` to both construct and add to a node.
   *
   * \param[in] node_base A pointer to the base interface of a node.
   * \param[in] node_graph A pointer to an interface that allows getting graph information about
   *   a node.
   * \param[in] node_logging A pointer to an interface that allows getting a node's logger.
   * \param[in] action_name The action name.
   * \param[in] typesupport_lib A pointer to type support library for the action type
   * \param[in] action_typesupport_handle the action type support handle
   * \param[in] client_options Options to pass to the underlying `rcl_action::rcl_action_client_t`.
   */
  GenericClient(
    rclcpp::node_interfaces::NodeBaseInterface::SharedPtr node_base,
    rclcpp::node_interfaces::NodeGraphInterface::SharedPtr node_graph,
    rclcpp::node_interfaces::NodeLoggingInterface::SharedPtr node_logging,
    const std::string & action_name,
    std::shared_ptr<rcpputils::SharedLibrary> typesupport_lib,
    const rosidl_action_type_support_t * action_typesupport_handle,
    const rcl_action_client_options_t & client_options = rcl_action_client_get_default_options());

  /// Send an action goal and asynchronously get the result.
  /**
   * If the goal is accepted by an action server, the returned future is set to a `GenericClientGoalHandle::SharedPtr`.
   * If the goal is rejected by an action server, then the future is set to a `nullptr`.
   *
   * The goal handle in the future is used to monitor the status of the goal and get the final result.
   *
   * If callbacks were set in @param options, you will receive callbacks, as long as you hold a reference
   * to the shared pointer contained in the returned future, or rclcpp_action::GenericClient is destroyed. Dropping
   * the shared pointer to the goal handle will not cancel the goal. In order to cancel it, you must explicitly
   * call async_cancel_goal.
   *
   * WARNING this method has inconsistent behaviour and a memory leak bug.
   * If you set the result callback in @param options, the handle will be self referencing, and you will receive
   * callbacks even though you do not hold a reference to the shared pointer. In this case, the self reference will
   * be deleted if the result callback was received. If there is no result callback, there will be a memory leak.
   *
   * To prevent the memory leak, you may call stop_callbacks() explicit. This will delete the self reference.
   *
   * \param[in] goal The goal.
   * \param[in] goal_size  The size of goal.
   * \param[in] options Options for sending the goal request. Contains references to callbacks for
   *   the goal response (accepted/rejected), feedback, and the final result.
   * \return A future that completes when the goal has been accepted or rejected.
   *   If the goal is rejected, then the result will be a `nullptr`.
   */
  std::shared_future<typename GenericClientGoalHandle::SharedPtr>
  async_send_goal(
    const Goal goal,
    size_t goal_size,
    const SendGoalOptions & options = SendGoalOptions());

  /// Send an action goal request and asynchronously get the result.
  /**
   * \param[in] goal_request The goal request (uuid+goal).
   * \param[in] options Options for sending the goal request. Contains references to callbacks for
   *   the goal response (accepted/rejected), feedback, and the final result.
   * \return A future that completes when the goal has been accepted or rejected.
   *   If the goal is rejected, then the result will be a `nullptr`.
   */
  std::shared_future<typename GenericClientGoalHandle::SharedPtr>
  async_send_goal(
    const GoalRequest goal_request,
    const SendGoalOptions & options = SendGoalOptions());

  /// Asynchronously get the result for an active goal.
  /**
   * \throws exceptions::UnknownGoalHandleError If the goal unknown or already reached a terminal
   *   state, or if there was an error requesting the result.
   * \param[in] goal_handle The goal handle for which to get the result.
   * \param[in] result_callback Optional callback that is called when the result is received.
   * \return A future that is set to the goal result when the goal is finished.
   */
  std::shared_future<WrappedResult>
  async_get_result(
    typename GenericClientGoalHandle::SharedPtr goal_handle,
    ResultCallback result_callback = nullptr);

  /// Asynchronously request a goal be canceled.
  /**
   * \throws exceptions::UnknownGoalHandleError If the goal is unknown or already reached a
   *   terminal state.
   * \param[in] goal_handle The goal handle requesting to be canceled.
   * \param[in] cancel_callback Optional callback that is called when the response is received.
   *   The callback takes one parameter: a shared pointer to the CancelResponse message.
   * \return A future to a CancelResponse message that is set when the request has been
   * acknowledged by an action server.
   * See
   * <a href="https://github.com/ros2/rcl_interfaces/blob/master/action_msgs/srv/CancelGoal.srv">
   * action_msgs/CancelGoal.srv</a>.
   */
  std::shared_future<typename CancelResponse::SharedPtr>
  async_cancel_goal(
    typename GenericClientGoalHandle::SharedPtr goal_handle,
    CancelCallback cancel_callback = nullptr);

  /// Asynchronously request for all goals to be canceled.
  /**
   * \param[in] cancel_callback Optional callback that is called when the response is received.
   *   The callback takes one parameter: a shared pointer to the CancelResponse message.
   * \return A future to a CancelResponse message that is set when the request has been
   * acknowledged by an action server.
   * See
   * <a href="https://github.com/ros2/rcl_interfaces/blob/master/action_msgs/srv/CancelGoal.srv">
   * action_msgs/CancelGoal.srv</a>.
   */
  std::shared_future<typename CancelResponse::SharedPtr>
  async_cancel_all_goals(CancelCallback cancel_callback = nullptr);

  /// Stops the callbacks for the goal in a thread safe way
  /**
   * This will NOT cancel the goal, it will only stop the callbacks.
   *
   * After the call to this function, it is guaranteed that there
   * will be no more callbacks from the goal. This is not guaranteed
   * if multiple threads are involved, and the goal_handle is just
   * dropped.
   *
   * \param[in] goal_handle The goal were the callbacks shall be stopped
   */
  void
  stop_callbacks(typename GenericClientGoalHandle::SharedPtr goal_handle);

  /// Stops the callbacks for the goal in a thread safe way
  /**
   * For further information see stop_callbacks(typename GenericGoalHandle::SharedPtr goal_handle)
   */
  void
  stop_callbacks(const GoalUUID & goal_id);

  /// Asynchronously request all goals at or before a specified time be canceled.
  /**
   * \param[in] stamp The timestamp for the cancel goal request.
   * \param[in] cancel_callback Optional callback that is called when the response is received.
   *   The callback takes one parameter: a shared pointer to the CancelResponse message.
   * \return A future to a CancelResponse message that is set when the request has been
   * acknowledged by an action server.
   * See
   * <a href="https://github.com/ros2/rcl_interfaces/blob/master/action_msgs/srv/CancelGoal.srv">
   * action_msgs/CancelGoal.srv</a>.
   */
  std::shared_future<typename CancelResponse::SharedPtr>
  async_cancel_goals_before(
    const rclcpp::Time & stamp,
    CancelCallback cancel_callback = nullptr);
  virtual
  ~GenericClient();

private:
  /// \internal
  std::shared_ptr<void>
  create_message(IntrospectionMessageMembersPtr message_members) const;

  /// \internal
  std::shared_ptr<void>
  create_goal_response() const override
  {
    return create_message(goal_service_response_type_members_);
  }

  /// \internal
  std::shared_ptr<void>
  create_result_request() const
  {
    return create_message(result_service_request_type_members_);
  }

  /// \internal
  std::shared_ptr<void>
  create_result_response() const override
  {
    return create_message(result_service_response_type_members_);
  }

  /// \internal
  std::shared_ptr<void>
  create_cancel_response() const override
  {
    return create_message(cancel_service_response_type_members_);
  }

  /// \internal
  std::shared_ptr<void>
  create_feedback_message() const override
  {
    return create_message(feedback_type_members_);
  }

  /// \internal
  void
  handle_feedback_message(std::shared_ptr<void> message) override;

  /// \internal
  std::shared_ptr<void>
  create_status_message() const override
  {
    using GoalStatusMessage = action_msgs::msg::GoalStatusArray;
    return std::shared_ptr<void>(new GoalStatusMessage());
  }

  /// \internal
  void
  handle_status_message(std::shared_ptr<void> message) override;

  /// \internal
  void
  make_result_aware(typename GenericClientGoalHandle::SharedPtr goal_handle);

  /// \internal
  std::shared_future<typename CancelResponse::SharedPtr>
  async_cancel(
    typename CancelRequest::SharedPtr cancel_request,
    CancelCallback cancel_callback = nullptr);

  std::shared_ptr<rcpputils::SharedLibrary> ts_lib_;
  IntrospectionMessageMembersPtr goal_service_request_type_members_;
  IntrospectionMessageMembersPtr goal_service_response_type_members_;
  IntrospectionMessageMembersPtr result_service_request_type_members_;
  IntrospectionMessageMembersPtr result_service_response_type_members_;
  IntrospectionMessageMembersPtr cancel_service_response_type_members_;
  IntrospectionMessageMembersPtr feedback_type_members_;

  std::map<GoalUUID, typename GenericClientGoalHandle::WeakPtr> goal_handles_;
  std::recursive_mutex goal_handles_mutex_;
};
}  // namespace rbros2::compat

#include <string>

#include "rclcpp/node_interfaces/node_waitables_interface.hpp"

namespace rbros2::compat
{
using namespace ::rclcpp_action;  // NOLINT
/// Create an action generic client.
/**
 * This function is equivalent to \sa create_generic_client()` however is using the individual
 * node interfaces to create the client.
 *
 * \param[in] node_base_interface The node base interface of the corresponding node.
 * \param[in] node_graph_interface The node graph interface of the corresponding node.
 * \param[in] node_logging_interface The node logging interface of the corresponding node.
 * \param[in] node_waitables_interface The node waitables interface of the corresponding node.
 * \param[in] name The action name.
 * \param[in] type The action type.
 * \param[in] group The action client will be added to this callback group.
 *   If `nullptr`, then the action client is added to the default callback group.
 * \param[in] options Options to pass to the underlying `rcl_action_client_t`.
 * \return newly created generic client.
 */
typename GenericClient::SharedPtr
create_generic_client(
  rclcpp::node_interfaces::NodeBaseInterface::SharedPtr node_base_interface,
  rclcpp::node_interfaces::NodeGraphInterface::SharedPtr node_graph_interface,
  rclcpp::node_interfaces::NodeLoggingInterface::SharedPtr node_logging_interface,
  rclcpp::node_interfaces::NodeWaitablesInterface::SharedPtr node_waitables_interface,
  const std::string & name,
  const std::string & type,
  rclcpp::CallbackGroup::SharedPtr group = nullptr,
  const rcl_action_client_options_t & options = rcl_action_client_get_default_options());

/// Create an action generic client.
/**
 * \param[in] node The action client will be added to this node.
 * \param[in] name The action name.
 * \param[in] type The action type.
 * \param[in] group The action client will be added to this callback group.
 *   If `nullptr`, then the action client is added to the default callback group.
 * \param[in] options Options to pass to the underlying `rcl_action_client_t`.
 * \return newly created generic client.
 */
template<typename NodeT>
typename GenericClient::SharedPtr
create_generic_client(
  NodeT node,
  const std::string & name,
  const std::string & type,
  rclcpp::CallbackGroup::SharedPtr group = nullptr,
  const rcl_action_client_options_t & options = rcl_action_client_get_default_options())
{
  return create_generic_client(
    node->get_node_base_interface(),
    node->get_node_graph_interface(),
    node->get_node_logging_interface(),
    node->get_node_waitables_interface(),
    name,
    type,
    group,
    options);
}
}  // namespace rbros2::compat
