# frozen_string_literal: true

require 'components_helper'

class TestComponentsNodeInstanceWrapper < Minitest::Test
  include ComponentsHelper

  NodeInstanceWrapper = RbROS2::Components::NodeInstanceWrapper

  def test_wraps_ruby_nodes
    node = RbROS2::Node.new(unique_name)
    wrapper = NodeInstanceWrapper.new(node)

    assert_same node, wrapper.node_instance
    assert_instance_of RbROS2::NodeBaseInterface, wrapper.node_base_interface
    assert_equal "/#{unique_name}", wrapper.node_base_interface.fully_qualified_name
    lifecycle = RbROS2::Lifecycle::LifecycleNode.new(unique_name('_lc'))

    assert_same lifecycle, NodeInstanceWrapper.new(lifecycle).node_instance
  end

  def test_keeps_ruby_node_alive
    wrapper = NodeInstanceWrapper.new(RubyTalker.new(RbROS2::NodeOptions.new))
    GC.start

    assert_instance_of RubyTalker, wrapper.node_instance
    assert_equal 'hello', wrapper.node_instance.get_parameter('greeting').value
  end

  def test_empty_and_invalid
    empty = NodeInstanceWrapper.new

    assert_nil empty.node_instance
    assert_raises(RbROS2::Error) { empty.node_base_interface }
    assert_raises(TypeError) { NodeInstanceWrapper.new('node') }
  end

  def test_cpp_component_instance
    manager = RbROS2::Components::ComponentManager.new(nil, unique_name)
    resource = manager.get_component_resources('composition').assoc('composition::Talker')
    options = RbROS2::NodeOptions.new
    options.arguments = ['--ros-args', '-r', "__node:=#{unique_name('_talker')}"]
    wrapper = manager.create_component_factory(resource).create_node_instance(options)

    assert_instance_of RbROS2::Components::NodeInstance, wrapper.node_instance
    assert_raises(TypeError) { RbROS2::Components::NodeInstance.new }
    assert_equal "/#{unique_name('_talker')}", wrapper.node_base_interface.fully_qualified_name
  end

  def test_executor_accepts_node_base_interface
    executor = RbROS2::Executors::SingleThreadedExecutor.new
    base = NodeInstanceWrapper.new(RbROS2::Node.new(unique_name)).node_base_interface
    executor.add_node(base)
    executor.remove_node(base)
    executor.add_node(base)

    assert_raises(RbROS2::Error) { executor.add_node(base) }
  end
end
