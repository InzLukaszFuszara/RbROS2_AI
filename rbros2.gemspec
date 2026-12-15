# frozen_string_literal: true

require_relative 'lib/rbros2/version'

Gem::Specification.new do |spec|
  spec.name = 'rbros2'
  spec.version = RbROS2::VERSION
  spec.authors = ['Łukasz Fuszara']
  spec.summary = 'Ruby bindings for the ROS 2 C++ client library rclcpp'
  spec.homepage = 'https://github.com/InzLukaszFuszara/RbROS2_AI'
  spec.licenses = ['GPL-3.0-only', 'CC-BY-SA-4.0']
  spec.required_ruby_version = '>= 3.1'
  spec.files = Dir['lib/**/*.rb', 'ext/**/*.{rb,cpp,hpp}', '*.md', 'LICENSE*']
  spec.extensions = ['ext/rbros2/extconf.rb']
  spec.require_paths = ['lib']
  spec.metadata['rubygems_mfa_required'] = 'true'
end
