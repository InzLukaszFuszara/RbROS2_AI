# frozen_string_literal: true

require 'mkmf'

msvc = RbConfig::CONFIG['CC'].to_s.start_with?('cl')
default_prefix = msvc ? 'C:/dev/ros2_jazzy' : '/opt/ros/jazzy'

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

%w[rclcpp rcl rcutils rcpputils rosidl_runtime_c statistics_msgs__rosidl_typesupport_cpp].each do |lib|
  abort "missing ROS 2 library: #{lib} (source the ROS 2 setup script first)" unless have_library(lib)
end

create_makefile('rbros2/rbros2')
