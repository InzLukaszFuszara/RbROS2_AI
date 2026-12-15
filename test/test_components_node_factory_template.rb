# frozen_string_literal: true

require 'components_helper'

class TestComponentsNodeFactoryTemplate < Minitest::Test
  include ComponentsHelper

  NodeFactoryTemplate = RbROS2::Components::NodeFactoryTemplate

  def test_creates_nodes_of_the_class
    factory = NodeFactoryTemplate.new(RubyTalker)
    options = RbROS2::NodeOptions.new
    options.arguments = ['--ros-args', '-r', "__node:=#{unique_name}"]
    node = factory.create_node_instance(options).node_instance

    assert_kind_of RbROS2::Components::NodeFactory, factory
    assert_same RubyTalker, factory.node_class
    assert_instance_of RubyTalker, node
    assert_equal unique_name, node.name
  end

  def test_creates_lifecycle_nodes
    node = NodeFactoryTemplate.new(RubyLifecycle).create_node_instance(RbROS2::NodeOptions.new).node_instance

    assert_instance_of RubyLifecycle, node
    assert_equal 'inactive', node.configure.label
  end
end
