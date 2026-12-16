# frozen_string_literal: true

require 'rbros2'

RbROS2.init
LaserScan = RbROS2::Message.load('sensor_msgs/msg/LaserScan')
node = RbROS2::Node.new('fake_lidar')
publisher = node.create_publisher(LaserScan, 'scan', RbROS2::SensorDataQoS.new)

timer = node.create_wall_timer(RbROS2::Duration.new(0, 200_000_000)) do
  scan = LaserScan.new(
    header: { stamp: node.now.to_msg, frame_id: 'laser' },
    angle_min: -Math::PI / 2, angle_max: Math::PI / 2, angle_increment: Math::PI / 4,
    range_min: 0.1, range_max: 10.0,
    ranges: [1.0, 1.5, 2.0, 1.5, 1.0]
  )
  publisher.publish(scan)
end

node.logger.info('Publishing /scan')
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  timer.cancel
  RbROS2.shutdown if RbROS2.ok?
end
