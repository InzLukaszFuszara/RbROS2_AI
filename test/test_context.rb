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

    refute @options.shutdown_on_signal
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
