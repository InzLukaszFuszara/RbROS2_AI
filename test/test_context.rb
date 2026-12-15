# frozen_string_literal: true

require 'test_helper'

class TestInitOptions < Minitest::Test
  def setup
    @options = RbROS2::InitOptions.new
  end

  def test_auto_initialize_logging
    @options.auto_initialize_logging = false

    refute_predicate @options, :auto_initialize_logging?
  end

  def test_shutdown_on_signal
    @options.shutdown_on_signal = false

    refute_predicate @options, :shutdown_on_signal?
  end

  def test_domain_id
    @options.domain_id = 42

    assert_equal 42, @options.domain_id
  end
end

class TestContext < Minitest::Test
  def test_global_default
    context = RbROS2::Context.global_default

    assert_predicate context, :valid?
    assert_kind_of Integer, context.domain_id
  end

  def test_init_with_options_and_shutdown
    options = RbROS2::InitOptions.new
    options.domain_id = 7
    context = RbROS2::Context.new
    context.init([], options)

    assert_equal 7, context.init_options.domain_id
    assert context.shutdown('bye')
    assert_equal 'bye', context.shutdown_reason
    refute_predicate context, :valid?
  end

  def test_shutdown_callbacks
    context = RbROS2::Context.new
    context.init
    calls = []
    on = context.add_on_shutdown_callback { calls << :on }
    pre = context.add_pre_shutdown_callback { calls << :pre }
    removed = context.add_on_shutdown_callback { calls << :removed }
    proc = context.on_shutdown { calls << :plain }

    assert_kind_of RbROS2::OnShutdownCallbackHandle, on
    assert_same RbROS2::PreShutdownCallbackHandle, pre.class
    assert context.remove_on_shutdown_callback(removed)
    refute context.remove_pre_shutdown_callback(removed)
    assert_includes context.on_shutdown_callbacks, proc
    assert_equal 1, context.pre_shutdown_callbacks.size
    context.shutdown('done')

    assert_equal %i[pre on plain], calls
  end

  def test_global_on_shutdown
    context = RbROS2::Context.new
    context.init
    called = false
    RbROS2.on_shutdown(context) { called = true }
    RbROS2.shutdown(context)

    assert called
  end

  def test_shutdown_interrupts_sleep_for
    context = RbROS2::Context.new
    context.init
    thread = Thread.new { context.sleep_for(RbROS2::Duration.new(10)) }
    sleep 0.1
    context.shutdown('stop')

    refute thread.value
  end

  def test_interrupt_all_sleep_for
    assert_nil RbROS2::Context.global_default.interrupt_all_sleep_for
  end
end

class TestMultipleContexts < Minitest::Test
  STRING = 'std_msgs/msg/String'

  def new_context(domain_id)
    options = RbROS2::InitOptions.new
    options.domain_id = domain_id
    options.auto_initialize_logging = false
    context = RbROS2::Context.new
    context.init([], options)
    context
  end

  def node_in(context, node_name)
    options = RbROS2::NodeOptions.new
    options.context = context
    RbROS2::Node.new(node_name, options: options)
  end

  def executor_for(context)
    options = RbROS2::ExecutorOptions.new
    options.context = context
    RbROS2::Executors::SingleThreadedExecutor.new(options)
  end

  def test_ok_and_shutdown_per_context
    first = new_context(31)
    second = new_context(32)

    assert RbROS2.ok?(first)
    assert RbROS2.ok?(second)
    assert RbROS2.shutdown(first, 'first done')

    refute RbROS2.ok?(first)
    assert RbROS2.ok?(second)
    assert_predicate RbROS2, :ok?
    assert_equal 'first done', first.shutdown_reason
    assert RbROS2.shutdown(second)
  end

  def test_nodes_in_separate_contexts
    first = new_context(33)
    second = new_context(33)
    talker = node_in(first, 'mc_talker')
    listener = node_in(second, 'mc_listener')

    assert_equal 33, talker.node_base_interface.context.domain_id
    received = []
    subscription = listener.create_subscription(STRING, 'mc_chatter', 10) { |msg| received << msg.data }
    publisher = talker.create_publisher(STRING, 'mc_chatter', 10)
    executor = executor_for(second)
    executor.add_node(listener)
    deadline = Time.now + 5
    while received.empty? && Time.now < deadline
      publisher.publish(RbROS2::Message.load(STRING).new(data: 'hello'))
      executor.spin_some(RbROS2::Duration.new(0, 50_000_000))
    end

    assert_equal 'hello', received.first
    assert_equal 1, subscription.publisher_count
    RbROS2.shutdown(first)

    assert_predicate second, :valid?
    RbROS2.shutdown(second)
  end

  def test_shutdown_of_context_stops_its_executor
    context = new_context(34)
    node = node_in(context, 'mc_spinner')
    executor = executor_for(context)
    executor.add_node(node)
    thread = Thread.new { executor.spin }
    sleep 0.1
    RbROS2.shutdown(context)

    assert thread.join(5)
    assert_predicate RbROS2, :ok?
  end
end
