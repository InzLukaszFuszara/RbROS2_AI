# frozen_string_literal: true

require 'components_helper'

class TestComponentsNodeFactory < Minitest::Test
  include ComponentsHelper

  NodeFactory = RbROS2::Components::NodeFactory

  # Factory creating plain nodes named after a counter.
  class CountingFactory < NodeFactory
    attr_reader :count

    def initialize(prefix)
      super()
      @prefix = prefix
      @count = 0
    end

    def create_node_instance(options)
      @count += 1
      RbROS2::Components::NodeInstanceWrapper.new(RbROS2::Node.new("#{@prefix}_#{@count}", options: options))
    end
  end

  # Factory returning a wrong value.
  class WrongFactory < NodeFactory
    def create_node_instance(_options)
      :not_a_wrapper
    end
  end

  # Manager using the factories above for the package "factories".
  class Container < RbROS2::Components::ComponentManager
    FACTORIES = { 'counting' => -> { CountingFactory.new('counted') }, 'wrong' => -> { WrongFactory.new },
                  'abstract' => -> { NodeFactory.new } }.freeze

    def get_component_resources(package_name, _resource_index = 'rclcpp_components')
      package_name == 'factories' ? FACTORIES.keys.map { |name| [name, ''] } : super
    end

    def create_component_factory(resource)
      FACTORIES.fetch(resource.first).call
    end
  end

  def test_ruby_factory_called_from_ruby
    factory = CountingFactory.new(unique_name)
    wrapper = factory.create_node_instance(RbROS2::NodeOptions.new)

    assert_equal "#{unique_name}_1", wrapper.node_instance.name
    assert_equal 1, factory.count
  end

  def test_abstract_factory
    error = assert_raises(NotImplementedError) { NodeFactory.new.create_node_instance(RbROS2::NodeOptions.new) }

    assert_match(/create_node_instance/, error.message)
  end

  def test_factories_called_by_manager
    executor = RbROS2::Executors::SingleThreadedExecutor.new
    manager = Container.new(executor, unique_name)
    executor.add_node(manager)
    GC.start
    counted = load_node(executor, manager, package_name: 'factories', plugin_name: 'counting')

    assert_predicate counted, :success, counted.error_message
    assert_equal '/counted_1', counted.full_node_name
    wrong = load_node(executor, manager, package_name: 'factories', plugin_name: 'wrong')

    refute wrong.success
    assert_match(/TypeError: create_node_instance must return a NodeInstanceWrapper/, wrong.error_message)
    abstract = load_node(executor, manager, package_name: 'factories', plugin_name: 'abstract')

    refute abstract.success
    assert_match(/NotImplementedError/, abstract.error_message)
  ensure
    executor&.remove_node(manager) if manager
  end
end
