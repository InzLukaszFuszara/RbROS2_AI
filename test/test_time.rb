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
