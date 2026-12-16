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
  node.logger.info(format('Ramka %<frame>s, %<n>d pomiarów, najbliżej %<d>.1f m pod kątem %<a>.0f°, wiek %<age>s',
                          frame: scan.header.frame_id, n: scan.ranges.size, d: nearest,
                          a: angle * 180 / Math::PI, age: (node.now - stamp).seconds < 5 ? 'OK' : 'stary'))
  RbROS2.shutdown
end

node.logger.info("Czekam na #{subscription.topic_name}")
RbROS2.spin(node)
