# frozen_string_literal: true

require 'rbros2'

RbROS2.init
node = RbROS2::Node.new('configurator')
client = RbROS2::SyncParametersClient.new(node, '/robot_config')
abort 'Node /robot_config not available' unless client.wait_for_service(RbROS2::Duration.new(10))

timeout = RbROS2::Duration.new(5)
client.get_parameters(%w[robot_name wheel_radius sensors], timeout).each do |parameter|
  puts "#{parameter.name} = #{parameter.value.inspect} (#{parameter.type})"
end

results = client.set_parameters([RbROS2::Parameter.new('wheel_radius', 0.07),
                                 RbROS2::Parameter.new('robot_name', 'r3')], timeout)
puts "Changes successful: #{results.map(&:successful).inspect}"

names = client.list_parameters([], 1, timeout).names.reject { |name| name.include?('.') }
puts "Parameters of the remote node: #{names.sort.join(', ')}"
puts "New radius: #{client.get_parameters(['wheel_radius'], timeout).first.value}"
RbROS2.shutdown
