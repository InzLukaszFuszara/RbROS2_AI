# frozen_string_literal: true

require 'mkmf'

msvc = RbConfig::CONFIG['CC'].to_s.start_with?('cl')
default_prefix = msvc ? 'C:/dev/jazzy/install' : '/opt/ros/jazzy'

ENV.fetch('AMENT_PREFIX_PATH', default_prefix).split(File::PATH_SEPARATOR).each do |prefix|
  prefix = prefix.tr('\\', '/')
  Dir.glob(File.join(prefix, 'include', '*')).select { |d| File.directory?(d) }.each do |dir|
    # ROS headers are system headers: their warnings are not ours.
    $INCFLAGS << (msvc ? " -I\"#{dir}\"" : " -isystem \"#{dir}\"")
  end
  lib = File.join(prefix, 'lib')
  next unless File.directory?(lib)

  $LDFLAGS << (msvc ? " -libpath:\"#{lib}\"" : " -L#{lib} -Wl,-rpath,#{lib}")
end

$CXXFLAGS << if msvc
               ' /std:c++17 /EHsc /W3 /DNOMINMAX /D_USE_MATH_DEFINES'
             else
               ' -std=c++17 -Wall -Wextra -Wno-unused-parameter'
             end

%w[rclcpp rclcpp_action rclcpp_lifecycle component_manager rcl rcl_action rcl_lifecycle rcutils rcpputils
   rosidl_runtime_c statistics_msgs__rosidl_typesupport_cpp].each do |lib|
  abort "missing ROS 2 library: #{lib} (source the ROS 2 setup script first)" unless have_library(lib)
end

# rclcpp_action::GenericClient was backported to Jazzy in rclcpp_action 28.1.18.
generic_client = 'rclcpp_action/rclcpp_action/create_generic_client.hpp'
found = ENV.fetch('AMENT_PREFIX_PATH', default_prefix).split(File::PATH_SEPARATOR).any? do |prefix|
  File.exist?(File.join(prefix.tr('\\', '/'), 'include', generic_client))
end
abort 'rclcpp_action >= 28.1.18 required (missing create_generic_client.hpp): update ROS 2 Jazzy' unless found

create_makefile('rbros2/rbros2')
