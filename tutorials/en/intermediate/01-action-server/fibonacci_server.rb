# frozen_string_literal: true

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
Fibonacci = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
node = RbROS2::Node.new('fibonacci_server')
logger = node.logger

# The long task runs in its own thread so it does not block the executor.
execute = lambda do |goal_handle|
  sequence = [0, 1]
  (goal_handle.goal.order - 1).times do
    if goal_handle.canceling?
      goal_handle.canceled(sequence: sequence)
      next logger.info('Goal canceled')
    end
    sequence << (sequence[-1] + sequence[-2])
    goal_handle.publish_feedback(sequence: sequence)
    sleep 0.2
  end
  return unless goal_handle.executing?

  goal_handle.succeed(sequence: sequence)
  logger.info("Goal succeeded: #{sequence.inspect}")
end

server = RbROS2::Action.create_server(
  node, Fibonacci, 'fibonacci',
  handle_goal: lambda { |_goal_id, goal|
    logger.info("New goal: order = #{goal.order}")
    goal.order.between?(1, 40) ? :accept_and_execute : :reject
  },
  handle_cancel: ->(_goal_handle) { :accept },
  handle_accepted: ->(goal_handle) { Thread.new { execute.call(goal_handle) } }
)
logger.info("Action server ready (#{server.action_type})")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
