# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('param_watcher')
handler = RbROS2::ParameterEventHandler.new(node)

# Callback dla jednego parametru innego węzła.
speed_handle = handler.add_parameter_callback('max_speed', '/speed_limiter') do |parameter|
  node.logger.info("Węzeł /speed_limiter zmienił #{parameter.name} na #{parameter.value}")
end

# Callback dla wszystkich zdarzeń parametrów w systemie.
event_handle = handler.add_parameter_event_callback do |event|
  changed = RbROS2::ParameterEventHandler.get_parameters_from_event(event).map(&:name)
  node.logger.info("Zdarzenie z #{event.node}: #{changed.join(', ')}") unless changed.empty?
end

node.logger.info('Obserwuję parametry')
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C kończy program.
ensure
  handler.remove_parameter_callback(speed_handle)
  handler.remove_parameter_event_callback(event_handle)
  RbROS2.shutdown if RbROS2.ok?
end
