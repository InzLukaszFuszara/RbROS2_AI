# frozen_string_literal: true

require 'mkmf'

# ROS 2 for Windows is built with MSVC, whose C++ ABI differs from MinGW's.
if RUBY_PLATFORM.include?('mingw')
  abort 'RubyInstaller (MinGW) Ruby cannot link against ROS 2 built with MSVC: use Ruby mswin (see BUILDING_WINDOWS.md)'
end

msvc = RbConfig::CONFIG['CC'].to_s.start_with?('cl')
default_prefix = msvc ? 'C:/pixi_ws/ros2-windows' : '/opt/ros/jazzy'
prefixes = ENV.fetch('AMENT_PREFIX_PATH', default_prefix).split(File::PATH_SEPARATOR).map { |p| p.tr('\\', '/') }

# Packages whose headers the extension includes, directly or through rclcpp.
# Only these include/<package> directories are added: a full ROS 2 install has
# hundreds and the command line would get too long for cmd.exe/nmake.
ros_packages = %w[
  action_msgs builtin_interfaces composition_interfaces libstatistics_collector lifecycle_msgs rcl rcl_action
  rcl_interfaces rcl_lifecycle rcl_yaml_param_parser rclcpp rclcpp_action rclcpp_components rclcpp_lifecycle
  rcpputils rcutils rmw rosgraph_msgs rosidl_dynamic_typesupport rosidl_runtime_c rosidl_runtime_cpp
  rosidl_typesupport_interface rosidl_typesupport_introspection_c rosidl_typesupport_introspection_cpp
  service_msgs statistics_msgs tracetools type_description_interfaces unique_identifier_msgs
]

prefixes.each do |prefix|
  ros_packages.map { |pkg| File.join(prefix, 'include', pkg) }.select { |d| File.directory?(d) }.each do |dir|
    # ROS headers are system headers: their warnings are not ours.
    $INCFLAGS << (msvc ? " -I\"#{dir}\"" : " -isystem \"#{dir}\"")
  end
  lib = File.join(prefix, 'lib')
  next unless File.directory?(lib)

  $LDFLAGS << (msvc ? " -libpath:\"#{lib}\"" : " -L#{lib} -Wl,-rpath,#{lib}")
end

# MSVC: /EHs, not /EHsc. Ruby raises with longjmp, which MSVC implements by
# unwinding C++ frames; with /EHsc the compiler assumes extern "C" functions
# (rb_raise) never throw and the unwinder runs destructors of objects that
# were never constructed.
$CXXFLAGS << if msvc
               ' /std:c++17 /EHs /W3 /bigobj /DNOMINMAX /D_USE_MATH_DEFINES'
             else
               ' -std=c++17 -Wall -Wextra -Wno-unused-parameter'
             end

# Every library whose symbols the extension references directly: the MSVC
# linker (like `ld -z defs`) does not resolve them through other DLLs.
%w[rclcpp rclcpp_action rclcpp_lifecycle component_manager rcl rcl_action rcl_lifecycle rmw rcutils rcpputils
   rosidl_runtime_c rosidl_typesupport_introspection_cpp libstatistics_collector
   rcl_interfaces__rosidl_typesupport_cpp statistics_msgs__rosidl_typesupport_cpp].each do |lib|
  abort "missing ROS 2 library: #{lib} (source the ROS 2 setup script first)" unless have_library(lib)
end
# Tracepoints are compiled out on Windows, where ROS 2 ships no tracetools.lib.
have_library('tracetools')

# rclcpp_action::GenericClient was backported to Jazzy in rclcpp_action 28.1.18;
# older installs (the last Jazzy binaries for Windows ship 28.1.16) compile a
# copy of it. RBROS2_COMPAT_GENERIC_CLIENT=1 forces the copy (for testing).
generic_client = 'rclcpp_action/rclcpp_action/create_generic_client.hpp'
found = prefixes.any? { |prefix| File.exist?(File.join(prefix, 'include', generic_client)) }
if !found || ENV['RBROS2_COMPAT_GENERIC_CLIENT'] == '1'
  message "using the bundled copy of rclcpp_action::GenericClient\n"
  $defs << '-DRBROS2_COMPAT_GENERIC_CLIENT'
end

create_makefile('rbros2/rbros2')
