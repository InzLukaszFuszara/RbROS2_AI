# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('my_node', 'demo')

puts "Nazwa: #{node.name}"
puts "Przestrzeń nazw: #{node.namespace}"
puts "Pełna nazwa: #{node.fully_qualified_name}"
node.logger.info('Węzeł gotowy')

RbROS2.shutdown
