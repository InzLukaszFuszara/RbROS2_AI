# frozen_string_literal: true

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
AddTwoInts = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')
node = RbROS2::Node.new('callback_groups_demo')

service = node.create_service(AddTwoInts, 'add_two_ints') do |request, response|
  response.sum = request.a + request.b
end

# Timer i klient w osobnych grupach wzajemnie wykluczających się: odpowiedź
# klienta może zostać obsłużona, gdy callback timera wciąż czeka na wynik.
timer_group = node.create_callback_group(:mutually_exclusive)
# Z argumentem "one-group" klient trafia do grupy timera - zobacz, co się stanie.
client_group = args[1] == 'one-group' ? timer_group : node.create_callback_group(:mutually_exclusive)
client = node.create_client(AddTwoInts, 'add_two_ints', group: client_group)

calls = 0
timer = node.create_wall_timer(RbROS2::Duration.new(0, 200_000_000), group: timer_group) do
  calls += 1
  future = client.async_send_request(AddTwoInts::Request.new(a: calls, b: 10))
  status = future.wait_for(RbROS2::Duration.new(2))
  node.logger.info("Wywołanie #{calls}: #{status} -> #{status == :ready ? future.get.sum : '-'}")
  RbROS2.shutdown if calls == 3
end

executor = RbROS2::Executors::MultiThreadedExecutor.new
executor.add_node(node)
node.logger.info("Wątków executora: #{executor.number_of_threads}, usługa: #{service.service_name}")
executor.spin
timer.cancel
