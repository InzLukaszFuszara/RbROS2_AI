# frozen_string_literal: true

require 'rbros2'

RbROS2.init
AddTwoInts = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')
node = RbROS2::Node.new('slow_adder')

# Żądania czekają w kolejce; odpowiedź wysyła później timer, a executor
# w tym czasie obsługuje inne callbacki.
pending = []
service = node.create_service(AddTwoInts, 'slow_add', defer_response: true) do |request_id, request|
  node.logger.info("Przyjęto żądanie #{request_id.sequence_number}: #{request.a} + #{request.b}")
  pending << [request_id, request]
end

timer = node.create_wall_timer(RbROS2::Duration.new(1)) do
  pending.each do |request_id, request|
    service.send_response(request_id, AddTwoInts::Response.new(sum: request.a + request.b))
    node.logger.info("Odpowiedziano na żądanie #{request_id.sequence_number}")
  end
  pending.clear
end

node.logger.info('Wolny serwer gotowy')
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C kończy program.
ensure
  timer.cancel
  RbROS2.shutdown if RbROS2.ok?
end
