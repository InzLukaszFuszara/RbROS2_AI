# frozen_string_literal: true

require 'rbros2'

# Odczyt pliku YAML bez uruchamiania węzła.
map = RbROS2.parameter_map_from_yaml_file('robot.yaml')
map.each do |node_name, parameters|
  puts "#{node_name}: #{parameters.map { |p| "#{p.name}=#{p.value}" }.sort.join(', ')}"
end
