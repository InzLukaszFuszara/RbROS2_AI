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

  def test_history_switching
    qos = RbROS2::QoS.new(5).keep_all

    assert_equal :keep_all, qos.history
    qos.keep_last(7)

    assert_equal :keep_last, qos.history
    assert_equal 7, qos.depth
  end

  def test_duration_policies
    qos = RbROS2::QoS.new(1).lifespan(RbROS2::Duration.new(3)).liveliness_lease_duration(RbROS2::Duration.new(4))

    assert_equal RbROS2::Duration.new(3), qos.lifespan
    assert_equal RbROS2::Duration.new(4), qos.liveliness_lease_duration
    refute_equal RbROS2::QoS.new(1), qos
  end

  def test_qos_check_compatible_ok_and_warning
    explicit = -> { RbROS2::QoS.new(1).durability_volatile.liveliness(:automatic) }
    ok = RbROS2.qos_check_compatible(explicit.call.reliable, explicit.call.best_effort)
    warning = RbROS2.qos_check_compatible(RbROS2::QoS.new(1).reliable, RbROS2::QoS.new(1).best_effort)

    assert_equal :ok, ok.compatibility
    assert_empty ok.reason
    assert_equal :warning, warning.compatibility
    assert_match(/liveliness/, warning.reason)
  end
end
