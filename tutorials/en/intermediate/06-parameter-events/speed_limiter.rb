# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('speed_limiter')
node.declare_parameter('max_speed', 1.0)

# Keep the handle: dropping it unregisters the callback.
validation = node.add_on_set_parameters_callback do |parameters|
  bad = parameters.find { |p| p.name == 'max_speed' && !p.value.between?(0.0, 5.0) }
  bad ? { successful: false, reason: 'max_speed must be within 0..5' } : { successful: true }
end

watcher = node.add_post_set_parameters_callback do |parameters|
  parameters.each { |p| node.logger.info("New value of #{p.name} = #{p.value}") }
end

node.logger.info('Ready for parameter changes')
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  node.remove_on_set_parameters_callback(validation)
  node.remove_post_set_parameters_callback(watcher)
  RbROS2.shutdown if RbROS2.ok?
end
