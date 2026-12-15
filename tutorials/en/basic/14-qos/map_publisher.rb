# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('map_publisher')

# A "latched" topic: the last message waits for late subscribers.
qos = RbROS2::QoS.new(1).reliable.transient_local
publisher = node.create_publisher(StringMsg, 'map_name', qos)
publisher.publish(StringMsg.new(data: 'floor 1'))

actual = publisher.actual_qos
node.logger.info("Published once; durability: #{actual.durability}, " \
                 "reliability: #{actual.reliability}, depth: #{actual.depth}")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
