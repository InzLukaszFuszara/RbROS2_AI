# frozen_string_literal: true

require 'rbros2'

# A time simulator: publishes /clock, time runs 10 times faster than real
# time, from 1000 s to 1030 s, and then the simulation "resets".
RbROS2.init
ClockMsg = RbROS2::Message.load('rosgraph_msgs/msg/Clock')
node = RbROS2::Node.new('sim_clock')
publisher = node.create_publisher(ClockMsg, '/clock', RbROS2::ClockQoS.new)

sim_time = RbROS2::Time.new(1000, 0, :ros_time)
step = RbROS2::Duration.new(0, 100_000_000)
timer = node.create_wall_timer(RbROS2::Duration.new(0, 10_000_000)) do
  sim_time += step
  sim_time = RbROS2::Time.new(1000, 0, :ros_time) if sim_time.seconds >= 1030
  publisher.publish(ClockMsg.new(clock: sim_time.to_msg))
end

node.logger.info('Publishing /clock')
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  timer.cancel
  RbROS2.shutdown if RbROS2.ok?
end
