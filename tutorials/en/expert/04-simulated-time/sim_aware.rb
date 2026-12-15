# frozen_string_literal: true

require 'rbros2'

# Started with --ros-args -p use_sim_time:=true it uses the time from /clock.
RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('sim_aware')
clock = node.clock
sim = node.get_parameter('use_sim_time').value

clock.wait_until_started(RbROS2::Duration.new(10)) if sim
node.logger.info("Simulated time active: #{clock.ros_time_is_active?}")

# A backward time jump of more than 1 s (e.g. a simulation reset).
jumped = !sim
threshold = RbROS2::JumpThreshold.new(min_backward: RbROS2::Duration.new(-1))
jump_handler = clock.create_jump_callback(threshold, post: lambda { |jump|
  node.logger.warn(format('Time jumped by %<delta>.1f s', delta: jump.delta.seconds))
  jumped = true
})
node.logger.info("Registered the time jump callback (#{jump_handler.class.name})")

# A timer on the node clock: with simulated time, 1 s of ROS time = 0.1 s of real time.
wall_start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
ticks = 0
timer = node.create_timer(RbROS2::Duration.new(1)) do
  ticks += 1
  node.logger.info(format('ROS time: %<ros>.1f s', ros: node.now.seconds))
  RbROS2.shutdown if ticks >= 5 && jumped
end

RbROS2.spin(node)
timer.cancel
rate = ticks / (Process.clock_gettime(Process::CLOCK_MONOTONIC) - wall_start)
puts "Ticks per real second: #{rate > 3 ? 'more' : 'less'} than 3"
