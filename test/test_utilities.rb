# frozen_string_literal: true

require 'test_helper'

class TestUtilities < Minitest::Test
  def test_ok
    assert_predicate RbROS2, :ok?
  end

  def test_remove_ros_arguments
    argv = %w[prog --foo --ros-args -r a:=b --]

    assert_equal %w[prog --foo], RbROS2.remove_ros_arguments(argv)
  end

  def test_sleep_for
    assert RbROS2.sleep_for(RbROS2::Duration.from_nanoseconds(1_000))
  end

  def test_signal_handlers
    assert_predicate RbROS2, :signal_handlers_installed?
    assert_equal :all, RbROS2.current_signal_handler_options
  end

  def test_shutdown_separate_context
    context = RbROS2::Context.new
    context.init

    assert RbROS2.ok?(context)
    assert RbROS2.shutdown(context, 'done')
    refute RbROS2.ok?(context)
  end

  def test_logging_directory
    assert_kind_of String, RbROS2.logging_directory
  end
end

class TestExpandName < Minitest::Test
  def test_expand_topic_or_service_name
    assert_equal '/ns/node/topic', RbROS2.expand_topic_or_service_name('~/topic', 'node', '/ns')
    assert_raises(RbROS2::Error) { RbROS2.expand_topic_or_service_name('bad name', 'node', '/ns') }
  end
end
