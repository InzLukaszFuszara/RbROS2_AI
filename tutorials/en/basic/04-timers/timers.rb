# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('timer_demo')

ticks = 0
fast = node.create_wall_timer(RbROS2::Duration.new(0, 200_000_000)) do
  ticks += 1
  node.logger.info("Tick #{ticks}")
end

# One-shot timer: cancels itself and stops the fast timer.
stopper = nil
stopper = node.create_wall_timer(RbROS2::Duration.new(1)) do
  stopper.cancel
  fast.cancel
  node.logger.info("Stopped after #{ticks} ticks")
  RbROS2.shutdown
end

RbROS2.spin(node)
puts "Fast timer canceled: #{fast.canceled?}"
