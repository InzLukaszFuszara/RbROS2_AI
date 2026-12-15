# frozen_string_literal: true

require_relative 'lib/rbros2/version'

Gem::Specification.new do |spec|
  spec.name = 'rbros2'
  spec.version = RbROS2::VERSION
  spec.authors = ['Łukasz Fuszara']
  spec.summary = 'Ruby bindings for the ROS 2 C++ client library rclcpp'
  spec.description = <<~DESC
    Native Ruby bindings for rclcpp, the ROS 2 C++ client library (reference
    distribution: ROS 2 Jazzy). Covers nodes, topics, services, parameters,
    executors, the ROS graph, wait sets, serialization, time sources and the
    other public rclcpp APIs, plus action servers and clients (rclcpp_action),
    with runtime message and action type support. The C++17
    extension is compiled at install time against the ROS 2 installation
    found through AMENT_PREFIX_PATH.
  DESC
  spec.homepage = 'https://github.com/InzLukaszFuszara/RbROS2_AI'
  spec.licenses = ['GPL-3.0-only', 'CC-BY-SA-4.0', 'Apache-2.0']
  spec.required_ruby_version = '>= 3.1'
  spec.requirements = ['ROS 2 Jazzy (rclcpp, rclcpp_action, rclcpp_lifecycle, rclcpp_components), setup script sourced',
                       'C++17 compiler']
  spec.files = Dir['lib/**/*.rb', 'ext/**/*.{rb,cpp,hpp}', '*.md', 'LICENSE*']
  spec.extensions = ['ext/rbros2/extconf.rb']
  spec.require_paths = ['lib']
  spec.metadata = {
    'source_code_uri' => spec.homepage,
    'changelog_uri' => "#{spec.homepage}/blob/main/CHANGELOG.md",
    'bug_tracker_uri' => "#{spec.homepage}/issues",
    'documentation_uri' => "#{spec.homepage}/blob/main/ROADMAP.md",
    'rubygems_mfa_required' => 'true'
  }
end
