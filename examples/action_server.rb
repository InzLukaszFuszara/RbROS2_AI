# frozen_string_literal: true

# Action server computing Fibonacci sequences
# (example_interfaces/action/Fibonacci) on +fibonacci+, publishing each new
# number as feedback. Goals run in their own threads.
#
#   ruby examples/action_server.rb [--ros-args ...]

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
Fibonacci = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
node = RbROS2::Node.new('fibonacci_action_server')
logger = node.logger

execute = lambda do |goal_handle|
  sequence = [0, 1]
  (goal_handle.goal.order - 1).times do
    if goal_handle.canceling?
      goal_handle.canceled(sequence: sequence)
      next logger.info('Goal canceled')
    end
    sequence << (sequence[-1] + sequence[-2])
    goal_handle.publish_feedback(sequence: sequence)
    sleep 0.1
  end
  goal_handle.succeed(sequence: sequence) if goal_handle.executing?
  logger.info("Goal succeeded: #{sequence.inspect}")
end

server = RbROS2::Action.create_server(
  node, Fibonacci, 'fibonacci',
  handle_goal: lambda { |_goal_id, goal|
    logger.info("Received goal request with order #{goal.order}")
    goal.order.positive? ? :accept_and_execute : :reject
  },
  handle_cancel: ->(_goal_handle) { :accept },
  handle_accepted: ->(goal_handle) { Thread.new { execute.call(goal_handle) } }
)
logger.info("Ready: #{server.action_type}")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C: rclcpp's signal handler has already shut the context down.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
