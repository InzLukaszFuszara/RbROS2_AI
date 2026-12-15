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
