# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('time_demo')

half = RbROS2::Duration.new(0, 500_000_000)
puts "Pół sekundy: #{half.seconds} s = #{half.nanoseconds} ns"
puts "Suma: #{(half + half).seconds} s, iloczyn: #{(half * 3).seconds} s"
puts "Porównanie: #{half < RbROS2::Duration.new(1)}"

start = node.now
puts "Zegar węzła: #{node.clock.clock_type}"
node.clock.sleep_for(half)
elapsed = node.now - start
puts "Minęło co najmniej 0.5 s: #{elapsed >= half}"

stamp = start.to_msg
puts "Znacznik builtin_interfaces/Time: sec=#{stamp.sec.positive?}, nanosec<1e9: #{stamp.nanosec < 1_000_000_000}"

steady = RbROS2::Clock.new(:steady_time)
puts "Zegar monotoniczny: #{steady.now.clock_type}"
RbROS2.shutdown
