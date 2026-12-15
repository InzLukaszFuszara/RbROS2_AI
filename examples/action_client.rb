# frozen_string_literal: true

# Sends one goal to the +fibonacci+ action server, prints the feedback and
# the result.
#
#   ruby examples/action_client.rb [ORDER] [--ros-args ...]

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
order = Integer(args.fetch(1, 10))
Fibonacci = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
node = RbROS2::Node.new('fibonacci_action_client')
client = RbROS2::Action.create_client(node, Fibonacci, 'fibonacci')
abort 'Action server not available.' unless client.wait_for_action_server(RbROS2::Duration.new(10))

options = RbROS2::Action::SendGoalOptions.new(
  feedback_callback: ->(_goal_handle, feedback) { node.logger.info("Feedback: #{feedback.sequence.inspect}") }
)
timeout = RbROS2::Duration.new(30)
goal_future = client.async_send_goal(Fibonacci::Goal.new(order: order), options)
status = false
if RbROS2.spin_until_future_complete(node, goal_future, timeout) != :success || !goal_future.get
  node.logger.error('Goal was rejected by the server')
else
  result_future = client.async_get_result(goal_future.get)
  if RbROS2.spin_until_future_complete(node, result_future, timeout) == :success
    wrapped = result_future.get
    node.logger.info("Result (#{wrapped.code}): #{wrapped.result.sequence.inspect}")
    status = wrapped.code == :succeeded
  end
end
RbROS2.shutdown
exit(status)
