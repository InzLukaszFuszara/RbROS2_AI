# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('graph_explorer')
publisher = node.create_publisher(StringMsg, 'status', 10)

# Wait until a subscriber of /status shows up in the graph.
node.logger.info('Waiting for a subscriber of /status...')
RbROS2.sleep_for(RbROS2::Duration.new(0, 200_000_000)) while RbROS2.ok? && node.count_subscribers('status').zero?

puts "Publishers of /status: #{node.count_publishers('status')}, subscribers: #{node.count_subscribers('status')}"
puts "Nodes: #{node.node_names.sort.join(', ')}"

topics = node.topic_names_and_types
puts "Type of /status: #{topics['/status'].join}"
node.get_subscriptions_info_by_topic('status').each do |info|
  puts "Subscriber: #{info.node_namespace.chomp('/')}/#{info.node_name} (#{info.qos_profile.reliability})"
end
publisher.publish(StringMsg.new(data: 'done'))
RbROS2.shutdown
