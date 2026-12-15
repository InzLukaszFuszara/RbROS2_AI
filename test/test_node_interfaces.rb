# frozen_string_literal: true

require 'test_helper'

class TestNodeInterfaces < Minitest::Test
  def setup
    options = RbROS2::NodeOptions.new
    options.enable_logger_service = false
    options.append_parameter_override('over', 5)
    @node = RbROS2::Node.new(name, '/ifc', options: options)
  end

  def test_getters
    {
      node_base_interface: RbROS2::NodeBaseInterface, node_clock_interface: RbROS2::NodeClockInterface,
      node_graph_interface: RbROS2::NodeGraphInterface, node_logging_interface: RbROS2::NodeLoggingInterface,
      node_timers_interface: RbROS2::NodeTimersInterface, node_topics_interface: RbROS2::NodeTopicsInterface,
      node_services_interface: RbROS2::NodeServicesInterface,
      node_parameters_interface: RbROS2::NodeParametersInterface,
      node_time_source_interface: RbROS2::NodeTimeSourceInterface,
      node_waitables_interface: RbROS2::NodeWaitablesInterface
    }.each { |getter, klass| assert_instance_of klass, @node.public_send(getter) }
  end

  def test_interface_keeps_node_alive
    base = RbROS2::Node.new('short_lived').node_base_interface
    GC.start

    assert_equal 'short_lived', base.name
  end

  def test_base_names
    base = @node.node_base_interface

    assert_equal [name, '/ifc', "/ifc/#{name}"], [base.name, base.namespace, base.fully_qualified_name]
    assert_predicate base.context, :valid?
    refute_predicate base, :use_intra_process_default?
    refute_predicate base, :enable_topic_statistics_default?
    assert_equal '/ifc/chatter', base.resolve_topic_or_service_name('chatter', false)
    assert_equal "/ifc/#{name}/srv", base.resolve_topic_or_service_name('~/srv', true, only_expand: true)
  end

  def test_base_callback_groups
    base = @node.node_base_interface
    group = base.create_callback_group(:reentrant, automatically_add_to_executor_with_node: false)
    groups = []
    base.for_each_callback_group { |g| groups << g }

    assert base.callback_group_in_node?(group)
    assert_includes groups, group
    assert_includes groups, base.default_callback_group
    refute_predicate base, :associated_with_executor_atomic?
  end

  def test_base_guard_condition
    base = @node.node_base_interface

    assert_instance_of RbROS2::GuardCondition, base.shared_notify_guard_condition
    assert_nil base.trigger_notify_guard_condition
  end

  def test_clock
    assert_equal :ros_time, @node.node_clock_interface.clock.clock_type
  end

  def test_graph
    graph = @node.node_graph_interface

    assert_includes graph.node_names, "/ifc/#{name}"
    assert_kind_of Integer, graph.count_graph_users
    assert_kind_of Hash, graph.topic_names_and_types
    assert_equal 0, graph.count_publishers('/ifc/none')
    event = graph.graph_event
    graph.notify_graph_change

    assert_predicate event, :check?
    assert_nil graph.wait_for_graph_change(event, RbROS2::Duration.new(0, 1_000_000))
    assert_nil graph.notify_shutdown
  end

  def test_logging
    logging = @node.node_logging_interface

    assert_equal "ifc.#{name}", logging.logger_name
    assert_equal logging.logger_name, logging.logger.name
    logging.create_logger_services(@node.node_services_interface)

    assert_includes @node.get_service_names_and_types_by_node(name, '/ifc').keys,
                    "/ifc/#{name}/get_logger_levels"
  end

  def test_topics
    topics = @node.node_topics_interface
    group = @node.create_callback_group(:mutually_exclusive, automatically_add_to_executor_with_node: false)
    publisher = @node.create_publisher('std_msgs/msg/String', 'out', 10)
    subscription = @node.create_subscription('std_msgs/msg/String', 'in', 10) { |_| nil }

    assert_nil topics.add_publisher(publisher, group)
    assert_nil topics.add_subscription(subscription, group)
    assert_equal '/ifc/out', topics.resolve_topic_name('out')
    assert_equal name, topics.node_base_interface.name
    assert_instance_of RbROS2::NodeTimersInterface, topics.node_timers_interface
  end

  def test_timers
    group = @node.create_callback_group(:mutually_exclusive, automatically_add_to_executor_with_node: false)
    timer = @node.create_wall_timer(RbROS2::Duration.new(1)) { nil }

    assert_nil @node.node_timers_interface.add_timer(timer, group)
  end

  def test_services
    services = @node.node_services_interface
    group = @node.create_callback_group(:mutually_exclusive, automatically_add_to_executor_with_node: false)
    definition = 'rcl_interfaces/srv/ListParameters'

    assert_nil services.add_service(@node.create_service(definition, 'svc') { |_req, _res| nil }, group)
    assert_nil services.add_client(@node.create_client(definition, 'svc'), group)
    assert_equal '/ifc/svc', services.resolve_service_name('svc')
  end

  def test_parameters
    parameters = @node.node_parameters_interface

    assert_equal 3, parameters.declare_parameter('a.b', 3)
    assert parameters.parameter?('a.b')
    assert_equal 3, @node.get_parameter('a.b').value
    assert_equal({ 'over' => 5 }, parameters.parameter_overrides)
    assert_equal ['b'], parameters.get_parameters_by_prefix('a').keys
    assert_nil parameters.get_parameters_by_prefix('none')
    assert_equal [:integer], parameters.get_parameter_types(['a.b'])
    assert parameters.set_parameters([RbROS2::Parameter.new('a.b', 4)]).first.successful
    assert_equal [4], parameters.get_parameters(['a.b']).map(&:value)
    assert_equal ['a.b'], parameters.list_parameters(['a'], 0).names
  end

  def test_parameter_callbacks
    parameters = @node.node_parameters_interface
    parameters.declare_parameter('cb', 1)
    seen = []
    handle = parameters.add_on_set_parameters_callback do |ps|
      seen.concat(ps.map(&:value))
      { successful: true }
    end

    assert parameters.set_parameters_atomically([RbROS2::Parameter.new('cb', 2)]).successful
    parameters.remove_on_set_parameters_callback(handle)

    assert_equal [2], seen
    assert_equal [''], parameters.describe_parameters(['cb']).map(&:description)
  end

  def test_waitables
    waitables = @node.node_waitables_interface
    waitable = RbROS2::Waitable.new

    assert_nil waitables.add_waitable(waitable)
    assert_nil waitables.remove_waitable(waitable)
  end
end
