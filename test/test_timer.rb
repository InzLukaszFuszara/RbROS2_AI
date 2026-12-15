# frozen_string_literal: true

require 'test_helper'

class TestTimer < Minitest::Test
  PERIOD = RbROS2::Duration.from_nanoseconds(5_000_000)

  def setup
    @node = RbROS2::Node.new(name)
  end

  def test_wall_timer_with_spin
    count = 0
    timer = @node.create_wall_timer(PERIOD) { raise StopIteration if (count += 1) == 3 }

    assert_raises(StopIteration) { RbROS2.spin(@node) }
    assert_equal 3, count
    assert_predicate timer, :steady?
  end

  def test_timer_state
    timer = @node.create_wall_timer(PERIOD, autostart: false) { nil }

    assert_predicate timer, :canceled?
    timer.reset

    refute_predicate timer, :canceled?
    assert_operator timer.time_until_trigger, :<=, PERIOD
    timer.cancel

    assert_predicate timer, :canceled?
  end

  def test_node_and_free_timers
    calls = []
    @node.create_timer(PERIOD) { calls << :node }
    RbROS2.create_timer(@node, RbROS2::Clock.new(:steady_time), PERIOD) { calls << :free }
    RbROS2.spin_all(@node, RbROS2::Duration.new(0, 50_000_000)) while calls.uniq.size < 2

    assert_equal %i[free node], calls.uniq.sort
  end

  def test_on_reset
    resets = []
    timer = @node.create_wall_timer(PERIOD) { nil }
    timer.on_reset { |count| resets << count }
    timer.reset

    assert_equal [1], resets
    timer.clear_on_reset_callback
  end

  def test_spin_interrupted_by_thread_kill
    thread = Thread.new { RbROS2.spin(@node) }
    sleep 0.1
    thread.kill

    assert thread.join(2)
  end
end

class TestRate < Minitest::Test
  def test_rate
    rate = RbROS2::Rate.new(200.0)

    assert rate.sleep
    assert_equal 5_000_000, rate.period.nanoseconds
    assert_equal :system_time, rate.type
  end

  def test_wall_rate
    rate = RbROS2::WallRate.new(RbROS2::Duration.from_nanoseconds(1_000_000))

    assert_equal :steady_time, rate.type
    assert_nil rate.reset
  end
end
