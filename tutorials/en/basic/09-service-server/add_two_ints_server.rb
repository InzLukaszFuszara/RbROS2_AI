# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('add_two_ints_server')

service = node.create_service('example_interfaces/srv/AddTwoInts', 'add_two_ints') do |request, response|
  response.sum = request.a + request.b
  node.logger.info("Request: a=#{request.a} b=#{request.b}, sum=#{response.sum}")
end
node.logger.info("Service ready: #{service.service_name}")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
