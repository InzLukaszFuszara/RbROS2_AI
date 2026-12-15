# frozen_string_literal: true

require 'test_helper'

class TestIntrospection < Minitest::Test
  STRING = 'std_msgs/msg/String'
  LIST = 'rcl_interfaces/srv/ListParameters'
  LONG = RbROS2::Duration.new(5)

  def setup
    @node = RbROS2::Node.new(name)
  end

  def spin_until(seconds = 5)
    deadline = Time.now + seconds
    RbROS2.spin_some(@node) until yield || Time.now > deadline

    assert yield
  end

  def test_jump_callbacks_on_sim_time_activation
    calls = []
    threshold = RbROS2::JumpThreshold.new(on_clock_change: true)
    handler = @node.clock.create_jump_callback(threshold, pre: -> { calls << :pre },
                                                          post: ->(jump) { calls << jump })

    assert_kind_of RbROS2::JumpHandler, handler
    assert_equal 0, threshold.min_forward.nanoseconds
    # The node's TimeSource reacts to the parameter event while spinning.
    @node.set_parameter(RbROS2::Parameter.new('use_sim_time', true))
    spin_until { calls.size >= 2 }

    assert_equal :pre, calls.first
    assert_equal :ros_time_activated, calls.last.clock_change
    assert_kind_of RbROS2::Duration, calls.last.delta
  end

  def test_time_source_with_clock_topic
    unattached = RbROS2::TimeSource.new(use_clock_thread: false)

    refute_predicate unattached, :use_clock_thread?
    refute_predicate unattached, :clock_thread_is_joinable?
    source = RbROS2::TimeSource.new(@node)
    clock = RbROS2::Clock.new(:ros_time)
    source.attach_clock(clock)
    @node.set_parameter(RbROS2::Parameter.new('use_sim_time', true))
    spin_until { clock.ros_time_is_active? }
    publisher = @node.create_publisher('rosgraph_msgs/msg/Clock', '/clock', 10)
    publisher.publish(publisher.message_type.new(clock: { sec: 42 }))
    spin_until { clock.now.nanoseconds == 42_000_000_000 }
    source.detach_clock(clock)
    source.detach_node
  end

  def test_content_filter
    options = RbROS2::SubscriptionOptions.new
    options.content_filter_options.filter_expression = 'data = %0'
    options.content_filter_options.expression_parameters = ["'b'"]
    received = []
    sub = @node.create_subscription(STRING, 'cft', 10, options: options) { |m| received << m.data }

    assert_predicate sub, :cft_enabled?
    assert_equal ["'b'"], sub.content_filter.expression_parameters
    publisher = @node.create_publisher(STRING, 'cft', 10)
    %w[a b].each { |d| publisher.publish(publisher.message_type.new(data: d)) }
    spin_until { received.any? }

    assert_equal ['b'], received
    sub.set_content_filter('data = %0', ["'c'"])

    assert_equal 'data = %0', sub.content_filter.filter_expression
  end

  def test_topic_statistics
    options = RbROS2::SubscriptionOptions.new
    stats = options.topic_stats_options
    stats.state = :enable
    stats.publish_topic = '/rbros2_statistics'
    stats.publish_period = RbROS2::Duration.new(0, 100_000_000)

    assert_equal :enable, options.topic_stats_options.state
    assert_equal 100_000_000, options.topic_stats_options.publish_period.nanoseconds
    assert_kind_of RbROS2::QoS, stats.qos
    metrics = []
    @node.create_subscription('statistics_msgs/msg/MetricsMessage', '/rbros2_statistics', 10) { |m| metrics << m }
    @node.create_subscription(STRING, 'stats', 10, options: options) { nil }
    spin_until { metrics.any? }

    assert_equal @node.name, metrics.first.measurement_source_name
    copy = RbROS2::TopicStatisticsOptions.new
    options.topic_stats_options = copy

    assert_equal :node_default, options.topic_stats_options.state
  end

  def test_network_flow_endpoints
    options = RbROS2::PublisherOptions.new

    assert_equal :not_required, options.require_unique_network_flow_endpoints
    options.require_unique_network_flow_endpoints = :optionally_required

    assert_equal :optionally_required, options.require_unique_network_flow_endpoints
    publisher = @node.create_publisher(STRING, 'flows', 10, options: options)
    endpoints = publisher.network_flow_endpoints

    assert_kind_of RbROS2::NetworkFlowEndpoint, endpoints.first
    assert_kind_of String, endpoints.first.transport_protocol
    assert_kind_of Integer, endpoints.first.transport_port
    assert_equal endpoints.first, publisher.network_flow_endpoints.first
    assert_kind_of Array, @node.create_subscription(STRING, 'flows', 10) { nil }.network_flow_endpoints
  end

  def test_service_introspection
    service = @node.create_service(LIST, 'introspected') { nil }
    client = @node.create_client(LIST, 'introspected')
    service.configure_introspection(@node.clock, RbROS2::SystemDefaultsQoS.new, :contents)
    client.configure_introspection(@node.clock, RbROS2::SystemDefaultsQoS.new, :metadata)

    assert_equal 2, @node.count_publishers('/introspected/_service_event')
    service.configure_introspection(@node.clock, RbROS2::SystemDefaultsQoS.new, :off)

    assert_raises(ArgumentError) { client.configure_introspection(@node.clock, RbROS2::QoS.new(1), :all) }
  end

  def test_logger_service
    options = RbROS2::NodeOptions.new
    options.enable_logger_service = true
    node = RbROS2::Node.new("#{name}_logged", options: options)
    client = @node.create_client('rcl_interfaces/srv/SetLoggerLevels', "/#{node.name}/set_logger_levels")

    assert client.wait_for_service(LONG)
    future = client.async_send_request({ levels: [{ name: node.logger.name, level: 10 }] })
    executor = RbROS2::Executors::SingleThreadedExecutor.new
    executor.add_node(@node)
    executor.add_node(node)

    assert_equal :success, executor.spin_until_future_complete(future, LONG)
    assert future.get.results.first.successful
    assert_equal :debug, node.logger.effective_level
  end

  def test_type_descriptions_interface
    assert_kind_of RbROS2::NodeTypeDescriptionsInterface, @node.node_type_descriptions_interface
    assert_includes @node.service_names_and_types.keys, "/#{@node.name}/get_type_description"
  end
end
