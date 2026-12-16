# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('timer_demo')

ticks = 0
fast = node.create_wall_timer(RbROS2::Duration.new(0, 200_000_000)) do
  ticks += 1
  node.logger.info("Tik #{ticks}")
end

# Timer jednorazowy: anuluje sam siebie i zatrzymuje szybki timer.
stopper = nil
stopper = node.create_wall_timer(RbROS2::Duration.new(1)) do
  stopper.cancel
  fast.cancel
  node.logger.info("Stop po #{ticks} tikach")
  RbROS2.shutdown
end

RbROS2.spin(node)
puts "Szybki timer anulowany: #{fast.canceled?}"
