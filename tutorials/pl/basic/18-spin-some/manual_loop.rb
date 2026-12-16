# frozen_string_literal: true

require 'rbros2'

RbROS2.init
Int32 = RbROS2::Message.load('std_msgs/msg/Int32')
node = RbROS2::Node.new('manual_loop')

publisher = node.create_publisher(Int32, 'numbers', 10)
total = 0
subscription = node.create_subscription(Int32, 'numbers', 10) { |msg| total += msg.data }

# Własna pętla programu: publikujemy, a potem obsługujemy gotowe callbacki.
1.upto(5) do |i|
  publisher.publish(Int32.new(data: i))
  RbROS2.sleep_for(RbROS2::Duration.new(0, 100_000_000))
  RbROS2.spin_some(node)
  puts "Krok #{i}: suma = #{total}"
end

executor = RbROS2::Executors::SingleThreadedExecutor.new
executor.add_node(node)
publisher.publish(Int32.new(data: 100))
executor.spin_once(RbROS2::Duration.new(2)) while total < 115
puts "Po spin_once: suma = #{total} (#{subscription.topic_name})"
RbROS2.shutdown
