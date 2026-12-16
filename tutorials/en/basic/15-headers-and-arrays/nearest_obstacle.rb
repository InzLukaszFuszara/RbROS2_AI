# frozen_string_literal: true

require 'rbros2'

RbROS2.init
LaserScan = RbROS2::Message.load('sensor_msgs/msg/LaserScan')
node = RbROS2::Node.new('nearest_obstacle')

subscription = node.create_subscription(LaserScan, 'scan', RbROS2::SensorDataQoS.new) do |scan|
  nearest = scan.ranges.min
  index = scan.ranges.index(nearest)
  angle = scan.angle_min + (index * scan.angle_increment)
  stamp = RbROS2::Time.from_msg(scan.header.stamp)
  node.logger.info(format('Frame %<frame>s, %<n>d ranges, nearest %<d>.1f m at %<a>.0f°, age %<age>s',
                          frame: scan.header.frame_id, n: scan.ranges.size, d: nearest,
                          a: angle * 180 / Math::PI, age: (node.now - stamp).seconds < 5 ? 'OK' : 'old'))
  RbROS2.shutdown
end

node.logger.info("Waiting on #{subscription.topic_name}")
RbROS2.spin(node)
