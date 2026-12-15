# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('qos_events')

# The subscriber expects a message at least every 300 ms (deadline).
sub_options = RbROS2::SubscriptionOptions.new
sub_options.event_callbacks = {
  deadline: ->(status) { node.logger.warn("Deadline missed! total: #{status[:total_count]}") },
  incompatible_qos: ->(status) { node.logger.error("Incompatible QoS, policy: #{status[:last_policy_kind]}") }
}
qos = RbROS2::QoS.new(10).reliable.deadline(RbROS2::Duration.new(0, 300_000_000))
subscription = node.create_subscription(StringMsg, 'heartbeat', qos, options: sub_options) do |msg|
  node.logger.info("Heartbeat: #{msg.data}")
end

# The publisher promises the same deadline but publishes less often - every 1 s.
pub_options = RbROS2::PublisherOptions.new
pub_options.event_callbacks = {
  deadline: ->(status) { node.logger.warn("Publisher missed its deadline (#{status[:total_count]})") }
}
publisher = node.create_publisher(StringMsg, 'heartbeat', qos, options: pub_options)
beats = 0
timer = node.create_wall_timer(RbROS2::Duration.new(1)) do
  publisher.publish(StringMsg.new(data: (beats += 1).to_s))
  RbROS2.shutdown if beats == 3
end

# A best effort publisher cannot serve a reliable subscriber: incompatible QoS.
weak_publisher = node.create_publisher(StringMsg, 'heartbeat', RbROS2::QoS.new(10).best_effort)

node.logger.info("Topic #{subscription.topic_name}, publishers: #{weak_publisher.topic_name}")
RbROS2.spin(node)
timer.cancel
