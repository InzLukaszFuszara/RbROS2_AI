# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('graph_explorer')
publisher = node.create_publisher(StringMsg, 'status', 10)

# Czekamy, aż w grafie pojawi się subskrybent tematu /status razem z nazwą
# swojego węzła (DDS może ogłosić uczestnika tematu przed jego węzłem).
node.logger.info('Czekam na subskrybenta /status...')
subscriber_known = lambda do
  node.count_subscribers('status').positive? &&
    node.get_subscriptions_info_by_topic('status').none? { |info| info.node_name == '_NODE_NAME_UNKNOWN_' }
end
RbROS2.sleep_for(RbROS2::Duration.new(0, 200_000_000)) while RbROS2.ok? && !subscriber_known.call

puts "Wydawców /status: #{node.count_publishers('status')}, subskrybentów: #{node.count_subscribers('status')}"
puts "Węzły: #{node.node_names.sort.join(', ')}"

topics = node.topic_names_and_types
puts "Typ /status: #{topics['/status'].join}"
node.get_subscriptions_info_by_topic('status').each do |info|
  puts "Subskrybent: #{info.node_namespace.chomp('/')}/#{info.node_name} (#{info.qos_profile.reliability})"
end
publisher.publish(StringMsg.new(data: 'koniec'))
RbROS2.shutdown
