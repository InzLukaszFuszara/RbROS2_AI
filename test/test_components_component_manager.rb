# frozen_string_literal: true

require 'components_helper'

class TestComponentsComponentManager < Minitest::Test
  include ComponentsHelper

  ComponentManager = RbROS2::Components::ComponentManager

  # Manager loading Ruby components and recording the overridden calls.
  class Container < ComponentManager
    include ComponentsHelper::RubyPackage

    attr_reader :calls

    def initialize(...)
      @calls = []
      super
    end

    def wrappers
      node_wrappers
    end

    def current_executor
      executor
    end

    protected

    def create_node_options(request)
      @calls << [:create_node_options, request.plugin_name]
      super
    end

    def add_node_to_executor(node_id)
      @calls << [:add_node_to_executor, node_id]
      super
    end

    def remove_node_from_executor(node_id)
      @calls << [:remove_node_from_executor, node_id]
      super
    end

    def on_load_node(request_header, request, response)
      @calls << [:on_load_node, request_header.class, request.class, response.class]
      super
      response.error_message = 'checked' if response.success
    end

    def on_list_nodes(request_header, request, response)
      @calls << [:on_list_nodes]
      super
    end
  end

  def setup
    @executor = RbROS2::Executors::SingleThreadedExecutor.new
  end

  def teardown
    @executor.remove_node(@manager) if @manager
  end

  def manager(klass = ComponentManager, **options)
    @manager = klass.new(@executor, unique_name, **options).tap { |m| @executor.add_node(m) }
  end

  def test_is_a_node_with_cpp_default_options
    node = ComponentManager.new

    assert_kind_of RbROS2::Node, node
    assert_equal 'ComponentManager', node.name
    refute_predicate node.node_options, :start_parameter_services?
    refute_predicate node.node_options, :start_parameter_event_publisher?
    assert node.parameter?('thread_num')

    options = RbROS2::NodeOptions.new
    named = ComponentManager.new(nil, unique_name, options: options)

    assert_equal unique_name, named.name
    assert_predicate named.node_options, :start_parameter_services?
  end

  def test_get_component_resources
    resources = ComponentManager.new(nil, unique_name).get_component_resources('composition')

    assert_includes resources.map(&:first), 'composition::Talker'
    assert(resources.all? { |_, path| File.absolute_path?(path) })
    error = assert_raises(RbROS2::Components::ComponentManagerException) do
      ComponentManager.new(nil, unique_name('_2')).get_component_resources('no_such_package')
    end
    assert_match(/Could not find requested resource/, error.message)
    assert_operator RbROS2::Components::ComponentManagerException, :<, RbROS2::Error
  end

  def test_create_component_factory
    node = ComponentManager.new(nil, unique_name)
    resource = node.get_component_resources('composition').assoc('composition::Talker')
    factory = node.create_component_factory(resource)

    assert_kind_of RbROS2::Components::NodeFactory, factory
    assert_nil node.create_component_factory(['composition::NoSuchClass', resource.last])
    assert_raises(RbROS2::Components::ComponentManagerException) do
      node.create_component_factory(['composition::Talker', '/no/such/library.so'])
    end
  end

  def test_load_list_and_unload_cpp_component
    node = manager
    topic = "#{unique_name}_chatter"
    received = Queue.new
    @executor.add_node(listener = RbROS2::Node.new(unique_name('_listener')))
    _sub = listener.create_subscription(STRING, topic, 10) { |msg| received << msg.data }

    response = load_node(@executor, node, package_name: 'composition', plugin_name: 'composition::Talker',
                                          node_name: 'cpp_talker', remap_rules: ["chatter:=#{topic}"])

    assert_predicate response, :success, response.error_message
    assert_equal '/cpp_talker', response.full_node_name
    assert_equal [[response.unique_id, '/cpp_talker']], list_nodes(@executor, node)
    spin_until { !received.empty? }

    assert_match(/Hello World/, received.pop)
    assert_predicate unload_node(@executor, node, response.unique_id), :success
    assert_empty list_nodes(@executor, node)
    refute_predicate unload_node(@executor, node, response.unique_id), :success
  end

  def test_load_failures
    node = manager

    unknown = load_node(@executor, node, package_name: 'composition', plugin_name: 'composition::Nope')

    refute unknown.success
    assert_match(/Failed to find class/, unknown.error_message)
    missing = load_node(@executor, node, package_name: 'no_such_package', plugin_name: 'x')

    refute missing.success
    assert_match(/Could not find requested resource/, missing.error_message)
  end

  def test_loads_ruby_nodes_through_overrides
    node = manager(Container)
    talker = load_node(@executor, node, package_name: 'ruby_demo', plugin_name: 'ruby_demo::Talker',
                                        node_namespace: '/demo',
                                        parameters: [{ name: 'greeting',
                                                       value: { type: 4, string_value: 'hi' } }])
    lifecycle = load_node(@executor, node, package_name: 'ruby_demo', plugin_name: 'ruby_demo::Lifecycle')

    assert_predicate talker, :success, talker.error_message
    assert_equal '/demo/ruby_talker', talker.full_node_name
    assert_equal 'checked', talker.error_message
    assert_equal '/ruby_lifecycle', lifecycle.full_node_name
    instances = node.wrappers.transform_values(&:node_instance)

    assert_equal [talker.unique_id, lifecycle.unique_id], instances.keys
    assert_instance_of ComponentsHelper::RubyTalker, instances[talker.unique_id]
    assert_equal 'hi', instances[talker.unique_id].get_parameter('greeting').value
    assert_equal 'unconfigured', instances[lifecycle.unique_id].current_state.label
    assert_equal [[:on_load_node, RbROS2::RequestId, ComponentsHelper::LOAD_NODE::Request,
                   ComponentsHelper::LOAD_NODE::Response],
                  [:create_node_options, 'ruby_demo::Talker'], [:add_node_to_executor, talker.unique_id]],
                 node.calls.first(3)
    assert_predicate unload_node(@executor, node, lifecycle.unique_id), :success
    assert_includes node.calls, [:remove_node_from_executor, lifecycle.unique_id]
    assert_equal [[talker.unique_id, '/demo/ruby_talker']], list_nodes(@executor, node)
    assert_includes node.calls, [:on_list_nodes]
  end

  def test_component_constructor_error
    response = load_node(@executor, manager(Container), package_name: 'ruby_demo', plugin_name: 'ruby_demo::Broken')

    refute response.success
    assert_match(/Component constructor threw an exception: ArgumentError: broken component/, response.error_message)
  end

  # Raises ComponentManagerException from an override.
  class Refusing < ComponentManager
    def get_component_resources(package_name, _resource_index = 'rclcpp_components')
      raise RbROS2::Components::ComponentManagerException, "refused #{package_name}"
    end
  end

  def test_component_manager_exception_from_override
    response = load_node(@executor, manager(Refusing), package_name: 'any', plugin_name: 'x')

    refute response.success
    assert_equal 'refused any', response.error_message
  end

  def test_executor_accessors
    node = Container.new(@executor, unique_name)

    assert_same @executor, node.current_executor
    other = RbROS2::Executors::SingleThreadedExecutor.new
    node.executor = other

    assert_same other, node.current_executor
    node.executor = nil

    assert_nil node.current_executor
    assert_empty node.wrappers
  end

  private

  def spin_until
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + PERIOD.seconds
    until yield
      flunk 'condition not met' if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      @executor.spin_some(RbROS2::Duration.from_nanoseconds(100_000_000))
    end
  end
end
