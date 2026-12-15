# frozen_string_literal: true

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

# Components and container of this tutorial.
module RubyTutorial
  # A Ruby component: a node class whose constructor takes NodeOptions.
  class Echo < RbROS2::Node
    def initialize(options)
      super('echo', options: options)
      @publisher = create_publisher(StringMsg, 'echo', 10)
      @subscription = create_subscription(StringMsg, 'chatter', 10) do |message|
        logger.info("Echo: #{message.data}")
        @publisher.publish(StringMsg.new(data: message.data.upcase))
      end
    end
  end

  # The container knows the virtual package "ruby_tutorial" with the Echo
  # component; other packages (e.g. C++ components) are looked up in the
  # ament index as in C++.
  class Container < RbROS2::Components::ComponentManager
    PACKAGE = 'ruby_tutorial'
    COMPONENTS = { 'ruby_tutorial::Echo' => Echo }.freeze

    def get_component_resources(package_name, resource_index = 'rclcpp_components')
      package_name == PACKAGE ? COMPONENTS.keys.map { |name| [name, ''] } : super
    end

    def create_component_factory(resource)
      node_class = COMPONENTS[resource.first]
      node_class ? RbROS2::Components::NodeFactoryTemplate.new(node_class) : super
    end
  end
end

executor = RbROS2::Executors::SingleThreadedExecutor.new
manager = RubyTutorial::Container.new(executor)
executor.add_node(manager)
manager.logger.info("Container ready: #{manager.fully_qualified_name}")

begin
  executor.spin
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
