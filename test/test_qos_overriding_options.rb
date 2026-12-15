# frozen_string_literal: true

require 'test_helper'

class TestQosOverridingOptions < Minitest::Test
  STRING = 'std_msgs/msg/String'

  def node_with(overrides)
    options = RbROS2::NodeOptions.new
    overrides.each { |param, value| options.append_parameter_override(param, value) }
    RbROS2::Node.new(name, options: options)
  end

  def test_defaults
    options = RbROS2::QosOverridingOptions.new

    assert_empty options.policy_kinds
    assert_equal '', options.id
    assert_nil options.validation_callback
  end

  def test_policy_kinds_and_callback
    callback = proc { { successful: true } }
    options = RbROS2::QosOverridingOptions.new(%i[depth reliability], id: 'x', &callback)

    assert_equal %i[depth reliability], options.policy_kinds
    assert_equal 'x', options.id
    assert_same callback, options.validation_callback
    assert_raises(ArgumentError) { RbROS2::QosOverridingOptions.new(%i[loud]) }
    assert_raises(ArgumentError) { RbROS2::QosOverridingOptions.new([:depth] * 11) }
  end

  def test_with_default_policies
    options = RbROS2::QosOverridingOptions.with_default_policies(id: 'd')

    assert_equal %i[history depth reliability], options.policy_kinds
    assert_equal 'd', options.id
  end

  def test_policy_kind_to_cstr
    assert_equal 'reliability', RbROS2.qos_policy_kind_to_cstr(:reliability)
    assert_equal 'avoid_ros_namespace_conventions', RbROS2.qos_policy_kind_to_cstr(:avoid_ros_namespace_conventions)
  end

  def test_options_accessors
    publisher_options = RbROS2::PublisherOptions.new
    subscription_options = RbROS2::SubscriptionOptions.new
    publisher_options.qos_overriding_options = RbROS2::QosOverridingOptions.new([:depth], id: 'p')
    subscription_options.qos_overriding_options = RbROS2::QosOverridingOptions.new([:history])

    assert_equal 'p', publisher_options.qos_overriding_options.id
    assert_equal [:history], subscription_options.qos_overriding_options.policy_kinds
  end

  def test_publisher_override
    node = node_with('qos_overrides./qoo_pub.publisher.depth' => 7,
                     'qos_overrides./qoo_pub.publisher.reliability' => 'best_effort')
    options = RbROS2::PublisherOptions.new
    options.qos_overriding_options = RbROS2::QosOverridingOptions.new(%i[depth reliability])
    publisher = node.create_publisher(STRING, 'qoo_pub', 10, options: options)

    assert_equal 7, publisher.actual_qos.depth
    assert_equal :best_effort, publisher.actual_qos.reliability
    assert node.describe_parameter('qos_overrides./qoo_pub.publisher.depth').read_only
  end

  def test_subscription_override_with_id
    node = node_with('qos_overrides./qoo_sub.subscription_s.depth' => 3)
    options = RbROS2::SubscriptionOptions.new
    options.qos_overriding_options = RbROS2::QosOverridingOptions.new([:depth], id: 's')
    subscription = node.create_subscription(STRING, 'qoo_sub', 10, options: options) { |_| nil }

    assert_equal 3, subscription.actual_qos.depth
  end

  def test_validation_callback_rejects
    node = node_with('qos_overrides./qoo_bad.publisher.depth' => 500)
    seen = []
    options = RbROS2::PublisherOptions.new
    options.qos_overriding_options = RbROS2::QosOverridingOptions.new([:depth]) do |qos|
      seen << qos.depth
      RbROS2::RclInterfaces.message('SetParametersResult', { successful: false, reason: 'too deep' })
    end
    error = assert_raises(RbROS2::Exceptions::InvalidQosOverridesException) do
      node.create_publisher(STRING, 'qoo_bad', 10, options: options)
    end

    assert_equal [500], seen
    assert_match(/too deep/, error.message)
  end

  def test_generic_publisher_ignores_overrides
    node = node_with('qos_overrides./qoo_gen.publisher.depth' => 2)
    options = RbROS2::PublisherOptions.new
    options.qos_overriding_options = RbROS2::QosOverridingOptions.new([:depth])
    publisher = node.create_generic_publisher('qoo_gen', STRING, 10, options: options)

    assert_equal 10, publisher.actual_qos.depth
  end
end
