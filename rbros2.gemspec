# frozen_string_literal: true

require_relative 'lib/rbros2/version'

keywords = %w[
  ros ros2 rclcpp robotics robot jazzy dds middleware pubsub publisher subscriber
  services actions lifecycle components native-extension
]

Gem::Specification.new do |spec|
  spec.name = 'rbros2'
  spec.version = RbROS2::VERSION
  spec.authors = ['Łukasz Fuszara']
  spec.summary = 'Ruby bindings for ROS 2 built on rclcpp'
  spec.description = <<~DESC
    Ruby bindings for ROS 2 built on rclcpp. Write ROS 2 nodes in idiomatic
    Ruby: publishers, subscriptions, services, actions, parameters, timers,
    executors, lifecycle nodes and components. Native C++ extension tested on
    Linux x86_64/ARM64 and Windows (MSVC), Ruby 3.2–4.0.

    Reference distribution: ROS 2 Jazzy. The C++17 extension is compiled at
    install time against the ROS 2 installation of the active environment
    (source the ROS 2 setup script before `gem install`). Tested platforms:
    x86_64-linux and aarch64-linux (Ubuntu 24.04, GCC), Windows x64 with
    Ruby mswin (x64-mswin64, Visual Studio 2022). Tutorials (English and
    Polish): https://inzlukaszfuszara.github.io/RbROS2_AI/

    Keywords: #{keywords.join(', ')}.
  DESC
  spec.homepage = 'https://github.com/InzLukaszFuszara/RbROS2_AI'
  spec.licenses = ['GPL-3.0-only', 'CC-BY-SA-4.0', 'Apache-2.0']
  # Versions tested in CI: 3.2, 3.4 and 4.0 (.github/workflows/linux.yml, windows-wine.yml).
  spec.required_ruby_version = ['>= 3.2', '< 4.1']
  spec.requirements = [
    'ROS 2 Jazzy (rclcpp, rclcpp_action, rclcpp_lifecycle, rclcpp_components), setup script sourced',
    'C++17 compiler: GCC/Clang on Linux, MSVC (Visual Studio 2022 17.10+) with Ruby mswin on Windows',
    'Tested on x86_64-linux, aarch64-linux and x64-mswin64'
  ]
  spec.files = Dir['lib/**/*.rb', 'ext/**/*.{rb,cpp,hpp}', '*.md', 'LICENSE*']
  spec.extensions = ['ext/rbros2/extconf.rb']
  spec.require_paths = ['lib']
  spec.metadata = {
    'source_code_uri' => spec.homepage,
    'changelog_uri' => "#{spec.homepage}/blob/main/CHANGELOG.md",
    'bug_tracker_uri' => "#{spec.homepage}/issues",
    'documentation_uri' => 'https://inzlukaszfuszara.github.io/RbROS2_AI/',
    'keywords' => keywords.join(' '),
    'ros_distribution' => 'jazzy',
    'ruby_versions' => '3.2, 3.4, 4.0',
    'supported_platforms' => 'x86_64-linux, aarch64-linux, x64-mswin64',
    'rubygems_mfa_required' => 'true'
  }
end
