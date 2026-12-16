# frozen_string_literal: true

require 'rbros2'

# Removes the ROS arguments (--ros-args ...) and returns the rest of the command line.
args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
count = Integer(args.fetch(1, 3))

StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('talker')
publisher = node.create_publisher(StringMsg, 'chatter', 10)
node.logger.info("Node #{node.fully_qualified_name} publishes on #{publisher.topic_name}")

sent = 0
timer = node.create_wall_timer(RbROS2::Duration.new(0, 300_000_000)) do
  publisher.publish(StringMsg.new(data: "message #{sent += 1}"))
  RbROS2.shutdown if sent >= count
end

RbROS2.spin(node)
timer.cancel
puts "Sent #{sent} messages"
