# frozen_string_literal: true

# Publishes "Hello World: N" on +chatter+ every 0.5 s (rclcpp demo "talker").
#
#   ruby examples/talker.rb [count] [--ros-args ...]
#
# Stops after +count+ messages when given, otherwise runs until Ctrl-C.

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
limit = args[1]&.to_i
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

node = RbROS2::Node.new('talker')
publisher = node.create_publisher(StringMsg, 'chatter', 10)
count = 0
timer = node.create_wall_timer(RbROS2::Duration.new(0, 500_000_000)) do
  count += 1
  message = StringMsg.new(data: "Hello World: #{count}")
  node.logger.info("Publishing: '#{message.data}'")
  publisher.publish(message)
  RbROS2.shutdown if limit && count >= limit
end

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C: rclcpp's signal handler has already shut the context down.
ensure
  timer.cancel
  RbROS2.shutdown if RbROS2.ok?
end
