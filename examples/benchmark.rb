# frozen_string_literal: true

# Rough performance figures of the bindings in one process:
# message conversion, publish/receive throughput and service round trips.
#
#   ruby examples/benchmark.rb [count]

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
COUNT = Integer(args.fetch(1, 2000))
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
AddTwoInts = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')

def measure(label, count)
  start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  yield
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
  puts format('%<label>-36s %<rate>10.0f /s  %<usec>8.1f us each', label: label, rate: count / elapsed,
                                                                   usec: elapsed * 1e6 / count)
end

node = RbROS2::Node.new('rbros2_benchmark')
message = StringMsg.new(data: 'x' * 64)
bytes = message.serialize

measure('serialize std_msgs/String', COUNT) { COUNT.times { message.serialize } }
measure('deserialize std_msgs/String', COUNT) { COUNT.times { StringMsg.deserialize(bytes) } }

received = 0
subscription = node.create_subscription(StringMsg, 'benchmark', RbROS2::QoS.new(COUNT).reliable) { received += 1 }
publisher = node.create_publisher(StringMsg, 'benchmark', RbROS2::QoS.new(COUNT).reliable)
RbROS2.spin_some(node) until publisher.subscription_count.positive?
measure('publish + receive (same process)', COUNT) do
  COUNT.times { publisher.publish(message) }
  RbROS2.spin_some(node) while received < COUNT
end

service = node.create_service(AddTwoInts, 'benchmark_add') { |req, res| res.sum = req.a + req.b }
client = node.create_client(AddTwoInts, 'benchmark_add')
client.wait_for_service(RbROS2::Duration.new(5))
calls = COUNT / 4
measure('service call round trip', calls) do
  calls.times do |i|
    future = client.async_send_request(AddTwoInts::Request.new(a: i, b: 1))
    RbROS2.spin_until_future_complete(node, future)
  end
end

puts "(#{subscription.topic_name}, #{service.service_name}; Ruby #{RUBY_VERSION}, #{ENV.fetch('RMW_IMPLEMENTATION',
                                                                                              'default RMW')})"
RbROS2.shutdown
