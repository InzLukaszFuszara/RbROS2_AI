# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

node = RbROS2::Node.new('listener')
received = 0
subscription = node.create_subscription(StringMsg, 'chatter', 10) do |message|
  received += 1
  node.logger.info("Usłyszałem: [#{message.data}]")
  RbROS2.shutdown if received == 3
end
node.logger.info("Słucham na #{subscription.topic_name}")

RbROS2.spin(node)
puts "Odebrano #{received} wiadomości"
