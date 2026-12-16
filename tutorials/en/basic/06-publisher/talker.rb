# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

node = RbROS2::Node.new('talker')
publisher = node.create_publisher(StringMsg, 'chatter', 10)

count = 0
timer = node.create_wall_timer(RbROS2::Duration.new(0, 500_000_000)) do
  count += 1
  message = StringMsg.new(data: "Hello World: #{count}")
  node.logger.info("Publishing: '#{message.data}'")
  publisher.publish(message)
end

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C: the rclcpp signal handler has already shut the context down.
ensure
  timer.cancel
  RbROS2.shutdown if RbROS2.ok?
end
