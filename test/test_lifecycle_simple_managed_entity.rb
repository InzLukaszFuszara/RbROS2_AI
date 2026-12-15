# frozen_string_literal: true

require 'test_helper'

class TestLifecycleSimpleManagedEntity < Minitest::Test
  SimpleManagedEntity = RbROS2::Lifecycle::SimpleManagedEntity

  # Records activations and keeps the base behaviour.
  class Entity < SimpleManagedEntity
    attr_reader :events

    def initialize
      super
      @events = []
    end

    def on_activate
      @events << :activate
      super
    end

    def on_deactivate
      @events << :deactivate
      super
    end
  end

  # Gives access to the protected add_managed_entity.
  class Node < RbROS2::Lifecycle::LifecycleNode
    def manage(entity)
      add_managed_entity(entity)
    end
  end

  def test_activation_flag
    entity = SimpleManagedEntity.new

    refute_predicate entity, :activated?
    entity.on_activate

    assert_predicate entity, :activated?
    entity.on_deactivate

    refute_predicate entity, :activated?
    assert_kind_of RbROS2::Lifecycle::ManagedEntityInterface, entity
  end

  def test_subclass_managed_by_node
    node = Node.new("#{self.class.name.downcase}_#{name}")
    entity = Entity.new
    node.manage(entity)
    node.configure
    node.activate

    assert_predicate entity, :activated?
    node.deactivate

    refute_predicate entity, :activated?
    assert_equal %i[activate deactivate], entity.events
  end
end
