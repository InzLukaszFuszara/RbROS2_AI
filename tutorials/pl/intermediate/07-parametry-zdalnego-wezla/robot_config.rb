# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('robot_config')
node.declare_parameter('robot_name', 'r2')
node.declare_parameter('wheel_radius', 0.05)
node.declare_parameter('sensors', %w[lidar camera])
node.logger.info('Konfiguracja robota gotowa')

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C kończy program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
