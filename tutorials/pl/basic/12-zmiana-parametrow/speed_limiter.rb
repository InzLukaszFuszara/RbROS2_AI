# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('speed_limiter')
node.declare_parameter('max_speed', 1.0)

# Uchwyt trzeba przechowywać: porzucenie go wyrejestrowuje callback.
validation = node.add_on_set_parameters_callback do |parameters|
  bad = parameters.find { |p| p.name == 'max_speed' && !p.value.between?(0.0, 5.0) }
  bad ? { successful: false, reason: 'max_speed musi być w zakresie 0..5' } : { successful: true }
end

watcher = node.add_post_set_parameters_callback do |parameters|
  parameters.each { |p| node.logger.info("Nowa wartość #{p.name} = #{p.value}") }
end

node.logger.info('Gotowy do zmian parametrów')
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C kończy program.
ensure
  node.remove_on_set_parameters_callback(validation)
  node.remove_post_set_parameters_callback(watcher)
  RbROS2.shutdown if RbROS2.ok?
end
