# frozen_string_literal: true

require 'mkmf'

prefixes = ENV.fetch('AMENT_PREFIX_PATH', '/opt/ros/jazzy').split(':')
prefixes.each do |prefix|
  Dir.glob(File.join(prefix, 'include', '*')).select { |d| File.directory?(d) }.each do |dir|
    $INCFLAGS << " -I#{dir}"
  end
  lib = File.join(prefix, 'lib')
  $LDFLAGS << " -L#{lib} -Wl,-rpath,#{lib}" if File.directory?(lib)
end

$CXXFLAGS << ' -std=c++17 -Wall -Wextra -Wno-unused-parameter'

%w[rclcpp rcl rcutils rcpputils].each do |lib|
  abort "missing ROS 2 library: #{lib} (source /opt/ros/<distro>/setup.bash)" unless have_library(lib)
end

create_makefile('rbros2/rbros2')
