# frozen_string_literal: true

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('greeter')

node.declare_parameter('name', 'world', descriptor: { description: 'Who we greet' })
node.declare_parameter('repeat', 2)
node.declare_parameter('excited', false)

name = node.get_parameter('name').as_string
repeat = node.get_parameter('repeat').as_int
mark = node.get_parameter('excited').value ? '!' : '.'
repeat.times { node.logger.info("Hello, #{name}#{mark}") }

puts "Has 'name': #{node.parameter?('name')}, has 'speed': #{node.parameter?('speed')}"
puts "Description of 'name': #{node.describe_parameter('name').description}"
RbROS2.shutdown
