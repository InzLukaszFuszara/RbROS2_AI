# frozen_string_literal: true

require 'components_helper'

class TestComponentsComponentManagerIsolated < Minitest::Test
  include ComponentsHelper

  Isolated = RbROS2::Components::ComponentManagerIsolated

  # Isolated manager loading Ruby components.
  class Container < Isolated
    include ComponentsHelper::RubyPackage
  end

  def setup
    @executor = RbROS2::Executors::SingleThreadedExecutor.new
  end

  def teardown
    @executor.remove_node(@manager) if @manager
  end

  def test_is_a_component_manager
    manager = Isolated.new(nil, unique_name, executor_class: RbROS2::Executors::MultiThreadedExecutor)

    assert_kind_of RbROS2::Components::ComponentManager, manager
    assert_equal unique_name, manager.name
    assert_raises(ArgumentError) { Isolated.new(nil, unique_name('_bad'), executor_class: Object) }
  end

  def test_components_spin_on_dedicated_executors
    RbROS2::Components::ComponentManagerIsolated::EXECUTOR_KINDS.each_key do |executor_class|
      @manager = Container.new(@executor, unique_name("_#{executor_class.name.split('::').last.downcase}"),
                               executor_class: executor_class)
      @executor.add_node(@manager)
      check_isolated_components
      @executor.remove_node(@manager)
    end
    @manager = nil
  end

  private

  # Loads a C++ talker (spinning on its own thread) and a Ruby node whose
  # timer runs on the dedicated executor too, then unloads them.
  def check_isolated_components
    topic = "#{@manager.name}_chatter"
    received = Queue.new
    listener = RbROS2::Node.new("#{@manager.name}_listener")
    _sub = listener.create_subscription(STRING, topic, 10) { |msg| received << msg.data }
    @executor.add_node(listener)
    talker = load_node(@executor, @manager, package_name: 'composition', plugin_name: 'composition::Talker',
                                            node_name: "#{@manager.name}_talker", remap_rules: ["chatter:=#{topic}"])
    ruby = load_node(@executor, @manager, package_name: 'ruby_demo', plugin_name: 'ruby_demo::Talker',
                                          node_name: "#{@manager.name}_ruby")

    assert_predicate talker, :success, talker.error_message
    assert_predicate ruby, :success, ruby.error_message
    ticks = Queue.new
    node = @manager.send(:node_wrappers)[ruby.unique_id].node_instance
    timer = node.create_wall_timer(RbROS2::Duration.from_nanoseconds(10_000_000)) { ticks << Thread.current }
    spin_until { !received.empty? && ticks.size >= 2 }

    assert_match(/Hello World/, received.pop)
    assert_match(/\ARbROS2 worker \d+\z/, ticks.pop.name)
    timer.cancel

    assert_predicate unload_node(@executor, @manager, ruby.unique_id), :success
    assert_predicate unload_node(@executor, @manager, talker.unique_id), :success
    assert_empty list_nodes(@executor, @manager)
    @executor.remove_node(listener)
  end

  def spin_until
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + PERIOD.seconds
    until yield
      flunk 'condition not met' if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      @executor.spin_some(RbROS2::Duration.from_nanoseconds(100_000_000))
    end
  end
end
