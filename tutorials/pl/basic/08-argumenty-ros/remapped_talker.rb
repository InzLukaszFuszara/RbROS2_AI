# frozen_string_literal: true

require 'rbros2'

# Usuwa argumenty ROS (--ros-args ...) i zwraca resztę wiersza poleceń.
args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
count = Integer(args.fetch(1, 3))

StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('talker')
publisher = node.create_publisher(StringMsg, 'chatter', 10)
node.logger.info("Węzeł #{node.fully_qualified_name} publikuje na #{publisher.topic_name}")

sent = 0
timer = node.create_wall_timer(RbROS2::Duration.new(0, 300_000_000)) do
  publisher.publish(StringMsg.new(data: "wiadomość #{sent += 1}"))
  RbROS2.shutdown if sent >= count
end

RbROS2.spin(node)
timer.cancel
puts "Wysłano #{sent} wiadomości"
