# frozen_string_literal: true

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('drive')

# Grupa parametrów "wheels.*" z wartościami domyślnymi.
node.declare_parameters('wheels', { 'count' => 2, 'radius' => 0.05 })
node.declare_parameter('max_speed', 0.5)
node.declare_parameter('name', 'robot')

wheels = node.get_parameters('wheels')
puts "Koła: #{wheels['count']} x #{wheels['radius']} m"
puts "Prędkość: #{node.get_parameter('max_speed').value} m/s, nazwa: #{node.get_parameter('name').value}"
RbROS2.shutdown
