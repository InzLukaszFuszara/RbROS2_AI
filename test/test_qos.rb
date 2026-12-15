# frozen_string_literal: true

require 'test_helper'

class TestQoS < Minitest::Test
  def test_history
    assert_equal 5, RbROS2::QoS.new(5).depth
    assert_equal :keep_last, RbROS2::QoS.new(RbROS2::KeepLast.new(3)).history
    assert_equal :keep_all, RbROS2::QoS.new(RbROS2::KeepAll.new).history
  end

  def test_chainable_setters
    qos = RbROS2::QoS.new(10).best_effort.transient_local.deadline(RbROS2::Duration.new(2))

    assert_equal :best_effort, qos.reliability
    assert_equal :transient_local, qos.durability
    assert_equal RbROS2::Duration.new(2), qos.deadline
    assert_same qos, qos.liveliness(:manual_by_topic)
    assert_equal :manual_by_topic, qos.liveliness
    refute qos.avoid_ros_namespace_conventions
  end

  def test_profiles
    assert_equal :best_effort, RbROS2::SensorDataQoS.new.reliability
    assert_equal 1, RbROS2::ClockQoS.new.depth
    assert_equal 3, RbROS2::ParametersQoS.new(3).depth
    assert_equal :best_available, RbROS2::BestAvailableQoS.new.reliability
    assert_equal RbROS2::QoS.new(10), RbROS2::QoS.new(10)
  end

  def test_qos_check_compatible
    result = RbROS2.qos_check_compatible(RbROS2::QoS.new(1).best_effort, RbROS2::QoS.new(1).reliable)

    assert_equal :error, result.compatibility
    refute_empty result.reason
  end

  def test_invalid_policy
    assert_raises(ArgumentError) { RbROS2::QoS.new(1).reliability(:sometimes) }
  end
end
