# frozen_string_literal: true

# Service server adding two integers (example_interfaces/srv/AddTwoInts)
# on +add_two_ints+.
#
#   ruby examples/add_two_ints_server.rb [--ros-args ...]

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('add_two_ints_server')

service = node.create_service('example_interfaces/srv/AddTwoInts', 'add_two_ints') do |request, response|
  response.sum = request.a + request.b
  node.logger.info("Incoming request: a=#{request.a} b=#{request.b}, sum=#{response.sum}")
end
node.logger.info("Ready: #{service.service_name}")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C: rclcpp's signal handler has already shut the context down.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
