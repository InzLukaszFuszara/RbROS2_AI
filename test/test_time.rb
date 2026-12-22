# frozen_string_literal: true

require 'test_helper'

class TestDuration < Minitest::Test
  def test_construction
    assert_equal 1_500_000_000, RbROS2::Duration.new(1, 500_000_000).nanoseconds
    assert_in_delta 2.5, RbROS2::Duration.from_seconds(2.5).seconds
    assert_equal 7, RbROS2::Duration.from_nanoseconds(7).nanoseconds
  end

  def test_arithmetic_and_compare
    one = RbROS2::Duration.new(1)
    two = RbROS2::Duration.new(2)

    assert_equal two, one + one
    assert_equal one, two - one
    assert_equal two, one * 2
    assert_operator one, :<, two
    assert_operator RbROS2::Duration.max, :>, two
  end

  def test_negative_and_fractional_seconds
    duration = RbROS2::Duration.from_seconds(-1.5)

    assert_equal(-1_500_000_000, duration.nanoseconds)
    assert_in_delta(-1.5, duration.seconds)
    assert_operator duration, :<, RbROS2::Duration.new(0)
  end

  def test_comparable_helpers
    durations = [3, 1, 2].map { |s| RbROS2::Duration.new(s) }

    assert_equal [1, 2, 3].map { |s| RbROS2::Duration.new(s) }, durations.sort
    assert RbROS2::Duration.new(2).between?(RbROS2::Duration.new(1), RbROS2::Duration.new(3))
    assert_equal RbROS2::Duration.new(3), durations.max
  end
end

class TestTime < Minitest::Test
  def test_construction
    time = RbROS2::Time.new(3, 5, :steady_time)

    assert_equal 3_000_000_005, time.nanoseconds
    assert_equal :steady_time, time.clock_type
    assert_raises(RbROS2::Error) { RbROS2::Time.new(-1) }
  end

  def test_arithmetic
    time = RbROS2::Time.new(10)
    second = RbROS2::Duration.new(1)

    assert_equal RbROS2::Time.new(11), time + second
    assert_equal RbROS2::Time.new(9), time - second
    assert_equal second, time - RbROS2::Time.new(9)
    assert_operator RbROS2::Time.max, :>, time
  end

  def test_seconds_and_ordering
    early = RbROS2::Time.new(1, 250_000_000)
    late = RbROS2::Time.new(2)

    assert_in_delta 1.25, early.seconds
    assert_equal [early, late], [late, early].sort
    assert_equal RbROS2::Duration.new(0, 750_000_000), late - early
  end

  def test_different_clock_types_are_not_comparable
    assert_raises(RbROS2::Error) { RbROS2::Time.new(1, 0, :steady_time) - RbROS2::Time.new(1, 0, :system_time) }
  end
end

class TestClock < Minitest::Test
  def setup
    @clock = RbROS2::Clock.new(:steady_time)
  end

  def test_now
    assert_equal :steady_time, @clock.clock_type
    assert_operator @clock.now.nanoseconds, :>, 0
    refute_predicate RbROS2::Clock.new(:ros_time), :ros_time_is_active?
  end

  def test_sleep
    assert @clock.sleep_for(RbROS2::Duration.from_nanoseconds(1_000))
    assert @clock.sleep_until(@clock.now + RbROS2::Duration.from_nanoseconds(1_000))
  end

  def test_started
    assert_predicate @clock, :started?
    assert @clock.wait_until_started(RbROS2::Duration.new(1))
  end

  def test_cancel_sleep_or_wait
    sleeper = Thread.new { @clock.sleep_for(RbROS2::Duration.new(30)) }
    sleep 0.2
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    @clock.cancel_sleep_or_wait

    assert sleeper.join(5)
    refute sleeper.value
    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 5
  end
end

class TestTimeMessages < Minitest::Test
  def test_duration_msg
    duration = RbROS2::Duration.new(3, 4)

    assert_equal 3, duration.to_msg.sec
    assert_equal duration, RbROS2::Duration.from_msg(duration.to_msg)
  end

  def test_time_msg
    time = RbROS2::Time.new(5, 6, :ros_time)

    assert_equal 6, time.to_msg.nanosec
    assert_equal time, RbROS2::Time.from_msg(time.to_msg)
  end
end
