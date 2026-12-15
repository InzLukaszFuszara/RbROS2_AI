# frozen_string_literal: true

require 'test_helper'

# Shared fixtures of the RbROS2::Components tests.
module ComponentsHelper
  LOAD_NODE = RbROS2::ServiceDefinition.load('composition_interfaces/srv/LoadNode')
  UNLOAD_NODE = RbROS2::ServiceDefinition.load('composition_interfaces/srv/UnloadNode')
  LIST_NODES = RbROS2::ServiceDefinition.load('composition_interfaces/srv/ListNodes')
  STRING = RbROS2::Message.load('std_msgs/msg/String')
  PERIOD = RbROS2::Duration.new(10)

  # Ruby component: a node with a single-argument constructor.
  class RubyTalker < RbROS2::Node
    def initialize(options)
      super('ruby_talker', options: options)
      declare_parameter('greeting', 'hello')
    end
  end

  # Ruby lifecycle component.
  class RubyLifecycle < RbROS2::Lifecycle::LifecycleNode
    def initialize(options)
      super('ruby_lifecycle', options: options)
    end
  end

  # Component class whose constructor fails.
  class Broken
    def initialize(_options)
      raise ArgumentError, 'broken component'
    end
  end

  # Manager loading the Ruby components of the virtual package "ruby_demo".
  module RubyPackage
    CLASSES = { 'ruby_demo::Talker' => RubyTalker, 'ruby_demo::Lifecycle' => RubyLifecycle,
                'ruby_demo::Broken' => Broken }.freeze

    def get_component_resources(package_name, resource_index = 'rclcpp_components')
      return CLASSES.keys.map { |name| [name, ''] } if package_name == 'ruby_demo'

      super
    end

    def create_component_factory(resource)
      node_class = CLASSES[resource.first]
      node_class ? RbROS2::Components::NodeFactoryTemplate.new(node_class) : super
    end
  end

  # Unique name of a test's node.
  def unique_name(suffix = '')
    "#{self.class.name.downcase}_#{name}#{suffix}"
  end

  # Calls the container service +service+ (+load_node+, +unload_node+,
  # +list_nodes+) of +manager+ while spinning +executor+; returns the response.
  def call_container(executor, manager, service, type, **request)
    @client_node ||= RbROS2::Node.new(unique_name('_client')).tap { |node| executor.add_node(node) }
    client = @client_node.create_client(type, "#{manager.fully_qualified_name}/_container/#{service}")

    assert client.wait_for_service(PERIOD)
    future = client.async_send_request(type::Request.new(**request))

    assert_equal :success, executor.spin_until_future_complete(future, PERIOD)
    future.get
  end

  def load_node(executor, manager, **request)
    call_container(executor, manager, 'load_node', LOAD_NODE, **request)
  end

  def unload_node(executor, manager, unique_id)
    call_container(executor, manager, 'unload_node', UNLOAD_NODE, unique_id: unique_id)
  end

  def list_nodes(executor, manager)
    response = call_container(executor, manager, 'list_nodes', LIST_NODES)
    response.unique_ids.zip(response.full_node_names)
  end
end
