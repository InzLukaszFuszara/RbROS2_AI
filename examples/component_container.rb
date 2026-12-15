# frozen_string_literal: true

# Component container (rclcpp_components programs "component_container",
# "component_container_mt" and "component_container_isolated"): a
# ComponentManager spun by an executor, loading C++ components and the Ruby
# components of the virtual package "rbros2_examples" (Talker, Listener).
#
#   ruby examples/component_container.rb [--mt | --isolated] [--ros-args ...]
#   ros2 component load /ComponentManager composition composition::Talker
#   ros2 component load /ComponentManager rbros2_examples rbros2_examples::Listener
#   ros2 component list
#   ros2 component unload /ComponentManager 1

require 'rbros2'

argv = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV]).drop(1)
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

# Ruby components and containers of this example.
module RbROS2Examples
  # Ruby component publishing "Hello World: N" on +chatter+ every second
  # (like composition::Talker).
  class Talker < RbROS2::Node
    def initialize(options)
      super('talker', options: options)
      @count = 0
      @publisher = create_publisher(StringMsg, 'chatter', 10)
      @timer = create_wall_timer(RbROS2::Duration.new(1)) do
        message = StringMsg.new(data: "Hello World: #{@count += 1}")
        logger.info("Publishing: '#{message.data}'")
        @publisher.publish(message)
      end
    end
  end

  # Ruby component logging the messages on +chatter+ (like composition::Listener).
  class Listener < RbROS2::Node
    def initialize(options)
      super('listener', options: options)
      @subscription = create_subscription(StringMsg, 'chatter', 10) do |message|
        logger.info("I heard: [#{message.data}]")
      end
    end
  end

  # Loads the Ruby components by package and plugin name; anything else is
  # looked up in the ament index like in C++.
  module RubyComponents
    PACKAGE = 'rbros2_examples'
    CLASSES = { 'rbros2_examples::Talker' => Talker, 'rbros2_examples::Listener' => Listener }.freeze

    def get_component_resources(package_name, resource_index = 'rclcpp_components')
      package_name == PACKAGE ? CLASSES.keys.map { |name| [name, ''] } : super
    end

    def create_component_factory(resource)
      node_class = CLASSES[resource.first]
      node_class ? RbROS2::Components::NodeFactoryTemplate.new(node_class) : super
    end
  end

  # Container of the shared executor.
  class Container < RbROS2::Components::ComponentManager
    include RubyComponents
  end

  # Container giving each component its own executor and thread.
  class IsolatedContainer < RbROS2::Components::ComponentManagerIsolated
    include RubyComponents
  end
end

executor = argv.include?('--mt') ? RbROS2::Executors::MultiThreadedExecutor.new : RbROS2::Executors::SingleThreadedExecutor.new
container = argv.include?('--isolated') ? RbROS2Examples::IsolatedContainer : RbROS2Examples::Container
manager = container.new(executor)
executor.add_node(manager)
manager.logger.info("Ready: #{manager.fully_qualified_name}")

begin
  executor.spin
rescue Interrupt
  # Ctrl-C: rclcpp's signal handler has already shut the context down.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
