# frozen_string_literal: true

require 'test_helper'

class TestLifecycleNode < Minitest::Test
  LifecycleNode = RbROS2::Lifecycle::LifecycleNode
  STRING = 'std_msgs/msg/String'
  ADD_TWO_INTS = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')
  FIBONACCI = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
  PERIOD = RbROS2::Duration.new(5)

  # Records the transition callbacks; +returns+ overrides their results.
  class Recorder < LifecycleNode
    attr_reader :calls
    attr_accessor :returns

    def initialize(name, **options)
      super
      @calls = []
      @returns = {}
    end

    %i[on_configure on_cleanup on_shutdown on_activate on_deactivate on_error].each do |callback|
      define_method(callback) do |previous_state|
        @calls << [callback, previous_state.label]
        result = super(previous_state)
        value = @returns.fetch(callback, result)
        value.is_a?(Exception) ? raise(value) : value
      end
    end

    def entity(entity)
      add_managed_entity(entity)
    end

    def timer_handle(timer)
      add_timer_handle(timer)
    end
  end

  def setup
    @name = "#{self.class.name.downcase}_#{name}"
    @node = Recorder.new(@name)
  end

  def test_initial_state_and_node_api
    assert_equal [1, 'unconfigured'], [@node.current_state.id, @node.current_state.label]
    assert_equal @name, @node.name
    assert_equal '/', @node.namespace
    assert_equal "/#{@name}", @node.fully_qualified_name
    assert_kind_of RbROS2::NodeMethods, @node
    refute_kind_of RbROS2::Node, @node
    assert_kind_of RbROS2::Logger, @node.logger
    assert_kind_of RbROS2::Time, @node.now
    assert_kind_of RbROS2::NodeOptions, @node.node_options
  end

  def test_namespace_and_options
    options = RbROS2::NodeOptions.new
    options.start_parameter_services = false
    node = LifecycleNode.new('lc_ns', 'space', options: options)

    assert_equal '/space/lc_ns', node.fully_qualified_name
    refute_predicate node.node_options, :start_parameter_services?
  end

  def test_primary_transitions
    assert_equal 'inactive', @node.configure.label
    assert_equal(['active', :success], @node.activate(with_return_code: true).then { |s, c| [s.label, c] })
    assert_equal 'inactive', @node.deactivate.label
    assert_equal 'unconfigured', @node.cleanup.label
    assert_equal 'finalized', @node.shutdown.label
    assert_equal [[:on_configure, 'unconfigured'], [:on_activate, 'inactive'], [:on_deactivate, 'active'],
                  [:on_cleanup, 'inactive'], [:on_shutdown, 'unconfigured']], @node.calls
  end

  def test_callback_failure_and_error
    @node.returns[:on_configure] = :failure

    assert_equal(['unconfigured', :failure], @node.configure(with_return_code: true).then { |s, c| [s.label, c] })
    @node.returns[:on_configure] = :error

    assert_equal(['unconfigured', :error], @node.configure(with_return_code: true).then { |s, c| [s.label, c] })
    assert_equal %i[on_configure on_configure on_error], @node.calls.map(&:first)
  end

  def test_exception_in_callback_is_an_error
    @node.returns[:on_configure] = RuntimeError.new('boom')

    _state, code = @node.configure(with_return_code: true)

    assert_equal :error, code
    assert_equal :on_error, @node.calls.last.first
  end

  def test_invalid_callback_return_is_an_error
    @node.returns[:on_configure] = :maybe

    assert_equal :error, @node.configure(with_return_code: true).last
  end

  def test_trigger_transition
    assert_equal 'inactive', @node.trigger_transition(1).label
    transition = RbROS2::Lifecycle::Transition.new(3, 'activate')

    assert_equal(['active', :success],
                 @node.trigger_transition(transition, with_return_code: true).then { |s, c| [s.label, c] })
    assert_equal 'active', @node.trigger_transition(1).label # not available: state unchanged
  end

  def test_states_and_transitions
    assert_equal %w[unknown unconfigured inactive active finalized],
                 @node.available_states.map(&:label).first(5)
    assert_equal([[1, 'configure', 'unconfigured', 'configuring'], [5, 'shutdown', 'unconfigured', 'shuttingdown']],
                 @node.available_transitions.map { |t| [t.id, t.label, t.start_state.label, t.goal_state.label] })
    assert_operator @node.transition_graph.size, :>, 10
    assert(@node.transition_graph.all?(RbROS2::Lifecycle::Transition))
  end

  def test_register_callbacks
    previous = []

    assert(@node.register_on_configure { |state| (previous << state.label) && :failure })
    assert_equal :failure, @node.configure(with_return_code: true).last
    assert_equal ['unconfigured'], previous
    assert_empty @node.calls
    assert_raises(ArgumentError) { @node.register_on_activate }
  end

  def test_register_all_callbacks
    order = []

    %i[configure cleanup shutdown activate deactivate error].each do |name|
      assert(@node.public_send(:"register_on_#{name}") { (order << name) && :success })
    end
    @node.configure
    @node.activate
    @node.deactivate
    @node.cleanup
    @node.shutdown

    assert_equal %i[configure activate deactivate cleanup shutdown], order
  end

  def test_managed_publisher
    publisher = @node.create_publisher(STRING, 'lc_chatter', 10)

    assert_kind_of RbROS2::Lifecycle::LifecyclePublisher, publisher
    refute_predicate publisher, :activated?
    @node.configure
    @node.activate

    assert_predicate publisher, :activated?
    @node.deactivate

    refute_predicate publisher, :activated?
  end

  def test_managed_entities_are_protected
    entity = RbROS2::Lifecycle::SimpleManagedEntity.new

    assert_raises(NoMethodError) { @node.add_managed_entity(entity) }
    assert_raises(NoMethodError) { @node.add_timer_handle(nil) }
    @node.entity(entity)
    @node.configure
    @node.activate

    assert_predicate entity, :activated?
  end

  def test_add_timer_handle
    timer = @node.create_wall_timer(RbROS2::Duration.new(10)) { nil }

    assert_nil @node.timer_handle(timer)
    assert_raises(ArgumentError) { @node.create_wall_timer(RbROS2::Duration.new(1), autostart: false) { nil } }
  end

  def test_topics_and_timers
    received = []
    subscription = @node.create_subscription(STRING, 'lc_topic', 10) { |m| received << m.data }
    publisher = @node.create_generic_publisher('lc_topic', STRING, 10)
    timer = @node.create_timer(RbROS2::Duration.new(0, 10_000_000)) do
      publisher.publish(RbROS2::Message.load(STRING).new(data: 'hi').serialize)
    end
    spin_until { received.any? }
    timer.cancel

    assert_equal 'hi', received.first
    assert_equal 1, subscription.publisher_count
    assert_kind_of RbROS2::GenericSubscription,
                   @node.create_generic_subscription('lc_topic', STRING, 10) { |_m| nil }
  end

  def test_services
    service = @node.create_service(ADD_TWO_INTS, 'lc_add') { |req, res| res.sum = req.a + req.b }
    client = @node.create_client(ADD_TWO_INTS, 'lc_add')

    assert client.wait_for_service(PERIOD)
    future = client.async_send_request(ADD_TWO_INTS::Request.new(a: 2, b: 3))

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    assert_equal 5, future.get.sum
    assert_equal '/lc_add', service.service_name
    refute_respond_to @node, :create_generic_client
  end

  def test_parameters
    assert_equal 3, @node.declare_parameter('count', 3)
    assert_equal [1.5], @node.declare_parameters('ns', { 'x' => 1.5 })
    assert @node.parameter?('ns.x')
    assert @node.set_parameter(RbROS2::Parameter.new('count', 4)).successful
    assert_equal 4, @node.get_parameter('count').value
    assert_equal 7, @node.get_parameter_or('missing', 7)
    assert_includes @node.list_parameters([], 0).names, 'count'
    assert_raises(ArgumentError) { @node.declare_parameters('ns', {}, ignore_overrides: true) }
  end

  def test_parameter_client
    client = RbROS2::SyncParametersClient.new(@node, @name)

    @node.declare_parameter('remote', 'value')
    executor = RbROS2::Executors::SingleThreadedExecutor.new
    executor.add_node(@node)
    thread = Thread.new { executor.spin }

    assert client.wait_for_service(PERIOD)
    future = RbROS2::AsyncParametersClient.new(@node, @name).get_parameters(['remote'])

    assert_equal 'value', future.get.first.value
  ensure
    executor&.cancel
    thread&.join
    executor&.remove_node(@node)
  end

  def test_graph_and_interfaces
    @node.create_publisher(STRING, 'lc_graph', 10)

    assert_includes @node.node_names, "/#{@name}"
    assert_includes @node.topic_names_and_types.keys, '/lc_graph'
    assert_equal 1, @node.count_publishers('/lc_graph')
    assert_includes @node.service_names_and_types.keys, "/#{@name}/change_state"
    assert_equal 1, @node.get_publishers_info_by_topic('/lc_graph').size
    assert_kind_of RbROS2::Event, @node.graph_event
    assert_equal @name, @node.node_base_interface.name
    assert_kind_of RbROS2::NodeTypeDescriptionsInterface, @node.node_type_descriptions_interface
    refute_respond_to @node, :node_names_and_namespaces
  end

  def test_communication_interface
    services = LifecycleNode.new("#{@name}_quiet", enable_communication_interface: false).service_names_and_types

    refute_includes services.keys, "/#{@name}_quiet/change_state"
    names = @node.service_names_and_types.keys

    %w[change_state get_state get_available_states get_available_transitions get_transition_graph].each do |s|
      assert_includes names, "/#{@name}/#{s}"
    end
    assert_includes @node.topic_names_and_types.keys, "/#{@name}/transition_event"
  end

  def test_change_state_service
    change = @node.create_client('lifecycle_msgs/srv/ChangeState', "/#{@name}/change_state")

    assert change.wait_for_service(PERIOD)
    request = change.service_type::Request.new
    request.transition.id = 1
    future = change.async_send_request(request)

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    assert future.get.success
    assert_equal 'inactive', @node.current_state.label
  end

  def test_callback_groups_and_spin
    group = @node.create_callback_group(:reentrant)
    groups = []
    @node.for_each_callback_group { |g| groups << g }

    assert_includes groups, group
    assert_nil RbROS2.spin_some(@node)
    assert_nil RbROS2.spin_all(@node, RbROS2::Duration.new(0, 1_000_000))
  end

  def test_node_interface_overloads
    executor = RbROS2::Executors::SingleThreadedExecutor.new
    group = @node.create_callback_group(:reentrant, automatically_add_to_executor_with_node: false)
    executor.add_callback_group(group, @node)
    executor.spin_node_some(@node)
    timer = RbROS2.create_timer(@node, @node.clock, RbROS2::Duration.new(10)) { nil }
    events = RbROS2::AsyncParametersClient.on_parameter_event(@node) { nil }

    assert_kind_of RbROS2::Timer, timer
    assert_kind_of RbROS2::Subscription, events
    assert_includes executor.all_callback_groups, group
  end

  def test_action_server_on_lifecycle_node
    server = RbROS2::Action.create_server(
      @node, FIBONACCI, 'lc_fibonacci',
      handle_goal: ->(_id, _goal) { :accept_and_execute },
      handle_cancel: ->(_handle) { :accept },
      handle_accepted: ->(handle) { handle.succeed(sequence: [0, 1, 1]) }
    )
    client = RbROS2::Action.create_client(@node, FIBONACCI, 'lc_fibonacci')

    assert client.wait_for_action_server(PERIOD)
    goal = client.async_send_goal(FIBONACCI::Goal.new(order: 2))

    assert_equal :success, RbROS2.spin_until_future_complete(@node, goal, PERIOD)
    result = client.async_get_result(goal.get)

    assert_equal :success, RbROS2.spin_until_future_complete(@node, result, PERIOD)
    assert_equal [0, 1, 1], result.get.result.sequence
    assert_same FIBONACCI, server.action_type
  end

  private

  def spin_until(timeout = 5)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    until yield
      flunk 'timed out' if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      RbROS2.spin_some(@node)
    end
  end
end
