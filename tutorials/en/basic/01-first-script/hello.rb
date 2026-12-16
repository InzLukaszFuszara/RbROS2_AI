# frozen_string_literal: true

require 'rbros2'

puts "rbros2 #{RbROS2::VERSION}"

RbROS2.init
puts "ROS 2 running: #{RbROS2.ok?}"

RbROS2.shutdown
puts "After shutdown: #{RbROS2.ok?}"
