# frozen_string_literal: true

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
AddTwoInts = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')
node = RbROS2::Node.new('callback_groups_demo')

service = node.create_service(AddTwoInts, 'add_two_ints') do |request, response|
  response.sum = request.a + request.b
end

# Timer and client in separate mutually exclusive groups: the client's
# response can be handled while the timer callback is still waiting for it.
timer_group = node.create_callback_group(:mutually_exclusive)
# With the "one-group" argument the client joins the timer's group - see what happens.
client_group = args[1] == 'one-group' ? timer_group : node.create_callback_group(:mutually_exclusive)
client = node.create_client(AddTwoInts, 'add_two_ints', group: client_group)

calls = 0
timer = node.create_wall_timer(RbROS2::Duration.new(0, 200_000_000), group: timer_group) do
  calls += 1
  future = client.async_send_request(AddTwoInts::Request.new(a: calls, b: 10))
  status = future.wait_for(RbROS2::Duration.new(2))
  node.logger.info("Call #{calls}: #{status} -> #{status == :ready ? future.get.sum : '-'}")
  RbROS2.shutdown if calls == 3
end

executor = RbROS2::Executors::MultiThreadedExecutor.new
executor.add_node(node)
node.logger.info("Executor threads: #{executor.number_of_threads}, service: #{service.service_name}")
executor.spin
timer.cancel
