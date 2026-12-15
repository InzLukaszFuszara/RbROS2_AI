# frozen_string_literal: true

# Node with a parameter, validated on change and printed every second.
#
#   ruby examples/parameters.rb [--ros-args -p greeting:=Hi]
#   ros2 param set /parameters_example greeting Hello

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('parameters_example')
node.declare_parameter('greeting', 'Hello', descriptor: { description: 'Text printed by the timer' })

# The handle must be kept: dropping it unregisters the callback (as in rclcpp).
validation = node.add_on_set_parameters_callback do |parameters|
  empty = parameters.find { |p| p.name == 'greeting' && p.value.to_s.empty? }
  empty ? { successful: false, reason: 'greeting must not be empty' } : { successful: true }
end

timer = node.create_wall_timer(RbROS2::Duration.new(1)) do
  node.logger.info("greeting: #{node.get_parameter('greeting').as_string}")
end

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C: rclcpp's signal handler has already shut the context down.
ensure
  timer.cancel
  node.remove_on_set_parameters_callback(validation)
  RbROS2.shutdown if RbROS2.ok?
end
