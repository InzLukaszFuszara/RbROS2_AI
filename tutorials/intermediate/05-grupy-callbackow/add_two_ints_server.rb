# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('add_two_ints_server')

service = node.create_service('example_interfaces/srv/AddTwoInts', 'add_two_ints') do |request, response|
  response.sum = request.a + request.b
  node.logger.info("Żądanie: a=#{request.a} b=#{request.b}, suma=#{response.sum}")
end
node.logger.info("Usługa gotowa: #{service.service_name}")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C kończy program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
