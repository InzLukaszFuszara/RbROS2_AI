# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

# Dwa węzły w jednym procesie, obsługiwane przez jeden executor.
sensor = RbROS2::Node.new('sensor')
monitor = RbROS2::Node.new('monitor')

publisher = sensor.create_publisher(StringMsg, 'temperature', 10)
readings = [21.5, 22.0, 23.5]
timer = sensor.create_wall_timer(RbROS2::Duration.new(0, 200_000_000)) do
  publisher.publish(StringMsg.new(data: readings.shift.to_s)) unless readings.empty?
end

received = []
subscription = monitor.create_subscription(StringMsg, 'temperature', 10) do |msg|
  received << msg.data.to_f
  monitor.logger.info("Temperatura: #{msg.data} °C")
  RbROS2.shutdown if received.size == 3
end

executor = RbROS2::Executors::SingleThreadedExecutor.new
executor.add_node(sensor)
executor.add_node(monitor)
executor.spin
timer.cancel
puts "Średnia: #{(received.sum / received.size).round(2)} °C z #{subscription.topic_name}"
