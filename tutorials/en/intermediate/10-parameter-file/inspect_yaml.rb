# frozen_string_literal: true

require 'rbros2'

# Reads the YAML file without starting a node.
map = RbROS2.parameter_map_from_yaml_file('robot.yaml')
map.each do |node_name, parameters|
  puts "#{node_name}: #{parameters.map { |p| "#{p.name}=#{p.value}" }.sort.join(', ')}"
end
