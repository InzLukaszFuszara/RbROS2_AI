# frozen_string_literal: true

require 'rbros2'

RbROS2.init([$PROGRAM_NAME, *ARGV])
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('arm_controller', '/robot1')

relative = node.create_publisher(StringMsg, 'status', 10)
absolute = node.create_publisher(StringMsg, '/diagnostics', 10)
private_topic = node.create_publisher(StringMsg, '~/debug', 10)

puts "Względna:  status       -> #{relative.topic_name}"
puts "Absolutna: /diagnostics -> #{absolute.topic_name}"
puts "Prywatna:  ~/debug      -> #{private_topic.topic_name}"

gripper = node.create_sub_node('gripper')
grip = gripper.create_publisher(StringMsg, 'state', 10)
puts "Podwęzeł:  #{gripper.sub_namespace} -> #{grip.topic_name}"

base = node.node_base_interface
puts "Rozwinięcie nazwy usługi: #{base.resolve_topic_or_service_name('reset', true)}"
RbROS2.shutdown
