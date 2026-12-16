# frozen_string_literal: true

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
a = Integer(args.fetch(1, 2))
b = Integer(args.fetch(2, 3))
AddTwoInts = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')

node = RbROS2::Node.new('add_two_ints_client')
client = node.create_client(AddTwoInts, 'add_two_ints')
until client.wait_for_service(RbROS2::Duration.new(1))
  abort 'Przerwano oczekiwanie na usługę.' unless RbROS2.ok?
  node.logger.info('Usługa niedostępna, czekam dalej...')
end

future = client.async_send_request(AddTwoInts::Request.new(a: a, b: b))
result = RbROS2.spin_until_future_complete(node, future, RbROS2::Duration.new(10))
if result == :success
  node.logger.info("#{a} + #{b} = #{future.get.sum}")
else
  node.logger.error("Wywołanie nie powiodło się: #{result}")
end
RbROS2.shutdown
exit(result == :success)
