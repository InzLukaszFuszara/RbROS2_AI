# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('map_publisher')

# "Zatrzaśnięty" temat: ostatnia wiadomość czeka na spóźnionych subskrybentów.
qos = RbROS2::QoS.new(1).reliable.transient_local
publisher = node.create_publisher(StringMsg, 'map_name', qos)
publisher.publish(StringMsg.new(data: 'piętro 1'))

actual = publisher.actual_qos
node.logger.info("Opublikowano raz; trwałość: #{actual.durability}, " \
                 "niezawodność: #{actual.reliability}, głębokość: #{actual.depth}")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C kończy program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
