# frozen_string_literal: true

# Prints messages received on +chatter+ (rclcpp demo "listener").
#
#   ruby examples/listener.rb [count] [--ros-args ...]
#
# Stops after +count+ messages when given, otherwise runs until Ctrl-C.

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
limit = args[1]&.to_i
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

node = RbROS2::Node.new('listener')
received = 0
subscription = node.create_subscription(StringMsg, 'chatter', 10) do |message|
  received += 1
  node.logger.info("I heard: [#{message.data}]")
  $stdout.flush
  RbROS2.shutdown if limit && received >= limit
end
node.logger.info("Listening on #{subscription.topic_name}")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C: rclcpp's signal handler has already shut the context down.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
