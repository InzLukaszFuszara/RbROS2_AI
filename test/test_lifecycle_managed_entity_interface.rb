# frozen_string_literal: true

require 'test_helper'

class TestLifecycleManagedEntityInterface < Minitest::Test
  # Counts activations; raises on deactivation when asked to.
  class Entity < RbROS2::Lifecycle::ManagedEntityInterface
    attr_reader :events
    attr_accessor :failing

    def initialize
      super
      @events = []
    end

    def on_activate
      @events << :activate
    end

    def on_deactivate
      raise 'cannot deactivate' if failing

      @events << :deactivate
    end
  end

  # Gives access to the protected add_managed_entity.
  class Node < RbROS2::Lifecycle::LifecycleNode
    def manage(entity)
      add_managed_entity(entity)
    end
  end

  def setup
    @node = Node.new("#{self.class.name.downcase}_#{name}")
    @node.configure
  end

  def test_entity_follows_node
    entity = Entity.new
    @node.manage(entity)
    @node.activate
    @node.deactivate

    assert_equal %i[activate deactivate], entity.events
  end

  def test_pure_virtual_methods
    entity = RbROS2::Lifecycle::ManagedEntityInterface.new

    assert_raises(NotImplementedError) { entity.on_activate }
    assert_raises(NotImplementedError) { entity.on_deactivate }
    @node.manage(entity)

    assert_equal :error, @node.activate(with_return_code: true).last
  end

  def test_error_in_entity_fails_transition
    entity = Entity.new
    @node.manage(entity)
    @node.activate
    entity.failing = true

    assert_equal :error, @node.deactivate(with_return_code: true).last
  end

  def test_collected_entity_is_skipped
    @node.manage(Entity.new)
    GC.start

    assert_equal(['active', :success], @node.activate(with_return_code: true).then { |s, c| [s.label, c] })
  end

  def test_rejects_other_objects
    assert_raises(TypeError) { @node.manage(Object.new) }
    assert_raises(TypeError) { @node.manage(@node.create_generic_publisher('lc_other', 'std_msgs/msg/String', 1)) }
  end
end
