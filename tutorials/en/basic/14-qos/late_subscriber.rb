# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('late_subscriber')

qos = RbROS2::QoS.new(1).reliable.transient_local
subscription = node.create_subscription(StringMsg, 'map_name', qos) do |message|
  node.logger.info("Map: #{message.data}")
  RbROS2.shutdown
end

node.logger.info("Subscribed to #{subscription.topic_name}")
RbROS2.spin(node)
