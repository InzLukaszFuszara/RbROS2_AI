# frozen_string_literal: true

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
order = Integer(args.fetch(1, 6))
Fibonacci = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
node = RbROS2::Node.new('fibonacci_client')
client = RbROS2::Action.create_client(node, Fibonacci, 'fibonacci')
abort 'Action server not available.' unless client.wait_for_action_server(RbROS2::Duration.new(10))

exit_code = 1
options = RbROS2::Action::SendGoalOptions.new(
  goal_response_callback: lambda { |goal_handle|
    node.logger.info(goal_handle ? 'Goal accepted' : 'Goal rejected')
    RbROS2.shutdown unless goal_handle
  },
  feedback_callback: lambda { |_goal_handle, feedback|
    node.logger.info("Progress: #{feedback.sequence.last} (#{feedback.sequence.size} numbers)")
  },
  result_callback: lambda { |wrapped|
    node.logger.info("Result (#{wrapped.code}): #{wrapped.result.sequence.join(' ')}")
    exit_code = 0 if wrapped.code == :succeeded
    RbROS2.shutdown
  }
)

client.async_send_goal(Fibonacci::Goal.new(order: order), options)
RbROS2.spin(node)
exit(exit_code)
