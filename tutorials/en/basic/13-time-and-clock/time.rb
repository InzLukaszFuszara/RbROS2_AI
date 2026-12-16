# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('time_demo')

half = RbROS2::Duration.new(0, 500_000_000)
puts "Half a second: #{half.seconds} s = #{half.nanoseconds} ns"
puts "Sum: #{(half + half).seconds} s, product: #{(half * 3).seconds} s"
puts "Comparison: #{half < RbROS2::Duration.new(1)}"

start = node.now
puts "Node clock: #{node.clock.clock_type}"
node.clock.sleep_for(half)
elapsed = node.now - start
puts "At least 0.5 s passed: #{elapsed >= half}"

stamp = start.to_msg
puts "builtin_interfaces/Time stamp: sec=#{stamp.sec.positive?}, nanosec<1e9: #{stamp.nanosec < 1_000_000_000}"

steady = RbROS2::Clock.new(:steady_time)
puts "Monotonic clock: #{steady.now.clock_type}"
RbROS2.shutdown
