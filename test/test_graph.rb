# frozen_string_literal: true

require 'test_helper'

class TestGraph < Minitest::Test
  STRING = 'std_msgs/msg/String'
  LONG = RbROS2::Duration.new(5)

  def setup
    @node = RbROS2::Node.new(name, '/graph')
  end

  def test_nodes
    assert_includes @node.node_names, "/graph/#{name}"
    assert_includes @node.node_names_and_namespaces, [name, '/graph']
    assert_includes @node.node_names_with_enclaves.map(&:first), name
  end

  def test_topics_and_counts
    @node.create_publisher(STRING, 'chatter', 10)
    @node.create_subscription(STRING, 'chatter', 10) { nil }

    assert_equal [STRING], @node.topic_names_and_types['/graph/chatter']
    assert_equal 1, @node.count_publishers('/graph/chatter')
    assert_equal 1, @node.count_subscribers('/graph/chatter')
    assert_includes @node.get_publisher_names_and_types_by_node(name, '/graph').keys, '/graph/chatter'
    assert_includes @node.get_subscriber_names_and_types_by_node(name, '/graph').keys, '/graph/chatter'
  end

  def test_endpoint_info
    @node.create_publisher(STRING, 'info', 10)
    info = @node.get_publishers_info_by_topic('/graph/info').first

    assert_equal name, info.node_name
    assert_equal '/graph', info.node_namespace
    assert_equal STRING, info.topic_type
    assert_equal :publisher, info.endpoint_type
    assert_equal 16, info.endpoint_gid.size
    assert_kind_of RbROS2::QoS, info.qos_profile
    assert_match(/\ARIHS01_\h{64}\z/, info.topic_type_hash)
    assert_empty @node.get_subscriptions_info_by_topic('/graph/info')
  end

  def test_services_and_clients
    service = RbROS2::ServiceDefinition.load('rcl_interfaces/srv/ListParameters')
    @node.create_service(service, 'list') { nil }
    @node.create_client(service, 'list')

    assert_equal ['rcl_interfaces/srv/ListParameters'], @node.service_names_and_types['/graph/list']
    assert_equal 1, @node.count_services('/graph/list')
    assert_equal 1, @node.count_clients('/graph/list')
    assert_includes @node.get_service_names_and_types_by_node(name, '/graph').keys, '/graph/list'
    assert_includes @node.get_client_names_and_types_by_node(name, '/graph').keys, '/graph/list'
  end

  # The node gets its own context: rmw_fastrtps shares one graph guard
  # condition per context, so the GraphListener of a context notifies only
  # the first of its nodes with live graph events (left over by other tests).
  def test_graph_event
    init_options = RbROS2::InitOptions.new
    init_options.auto_initialize_logging = false
    context = RbROS2::Context.new
    context.init([], init_options)
    options = RbROS2::NodeOptions.new
    options.context = context
    node = RbROS2::Node.new(name, '/graph', options: options)
    event = node.graph_event
    node.create_publisher(STRING, 'event', 10)
    node.wait_for_graph_change(event, LONG)

    assert event.check_and_clear
    # Later graph changes (the node's other entities being discovered) may
    # set the graph event again at any time, so clearing is checked on an
    # event nothing else sets.
    other = RbROS2::Event.new

    refute other.set
    assert other.check_and_clear
    refute_predicate other, :check?
  ensure
    RbROS2.shutdown(context)
  end
end
