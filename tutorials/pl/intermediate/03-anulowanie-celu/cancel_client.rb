# frozen_string_literal: true

require 'rbros2'

RbROS2.init
Fibonacci = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
node = RbROS2::Node.new('cancel_client')
client = RbROS2::Action.create_client(node, Fibonacci, 'fibonacci')
abort 'Serwer akcji niedostępny.' unless client.wait_for_action_server(RbROS2::Duration.new(10))

feedbacks = 0
goal_handle = nil
options = RbROS2::Action::SendGoalOptions.new(
  feedback_callback: lambda { |handle, feedback|
    feedbacks += 1
    node.logger.info("Postęp #{feedbacks}: #{feedback.sequence.last}")
    goal_handle = handle if feedbacks == 3
  }
)
timeout = RbROS2::Duration.new(10)
goal_future = client.async_send_goal(Fibonacci::Goal.new(order: 30), options)
RbROS2.spin_until_future_complete(node, goal_future, timeout)
result_future = client.async_get_result(goal_future.get)

# Po trzecim komunikacie postępu prosimy serwer o anulowanie celu.
RbROS2.spin_some(node) until goal_handle
cancel_future = client.async_cancel_goal(goal_handle)
RbROS2.spin_until_future_complete(node, cancel_future, timeout)
node.logger.info("Prośba o anulowanie: #{cancel_future.get.goals_canceling.size} cel(e) w trakcie anulowania")

RbROS2.spin_until_future_complete(node, result_future, timeout)
wrapped = result_future.get
node.logger.info("Wynik (#{wrapped.code}): #{wrapped.result.sequence.size} liczb")
RbROS2.shutdown
exit(wrapped.code == :canceled)
