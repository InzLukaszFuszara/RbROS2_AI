# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('my_node', 'demo')

puts "Name: #{node.name}"
puts "Namespace: #{node.namespace}"
puts "Fully qualified name: #{node.fully_qualified_name}"
node.logger.info('Node ready')

RbROS2.shutdown
