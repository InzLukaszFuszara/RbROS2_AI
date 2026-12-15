# frozen_string_literal: true

require 'rbros2'

# Uruchamiany z --ros-args -p use_sim_time:=true korzysta z czasu z /clock.
RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('sim_aware')
clock = node.clock
sim = node.get_parameter('use_sim_time').value

clock.wait_until_started(RbROS2::Duration.new(10)) if sim
node.logger.info("Czas symulowany aktywny: #{clock.ros_time_is_active?}")

# Skok czasu wstecz o ponad 1 s (np. reset symulacji).
jumped = !sim
threshold = RbROS2::JumpThreshold.new(min_backward: RbROS2::Duration.new(-1))
jump_handler = clock.create_jump_callback(threshold, post: lambda { |jump|
  node.logger.warn(format('Skok czasu o %<delta>.1f s', delta: jump.delta.seconds))
  jumped = true
})
node.logger.info("Zarejestrowano callback skoków czasu (#{jump_handler.class.name})")

# Timer na zegarze węzła: przy czasie symulowanym 1 s ROS = 0,1 s rzeczywistej.
wall_start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
ticks = 0
timer = node.create_timer(RbROS2::Duration.new(1)) do
  ticks += 1
  node.logger.info(format('Czas ROS: %<ros>.1f s', ros: node.now.seconds))
  RbROS2.shutdown if ticks >= 5 && jumped
end

RbROS2.spin(node)
timer.cancel
rate = ticks / (Process.clock_gettime(Process::CLOCK_MONOTONIC) - wall_start)
puts "Tyknięć na sekundę rzeczywistą: #{rate > 3 ? 'więcej' : 'mniej'} niż 3"
