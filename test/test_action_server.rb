# frozen_string_literal: true

require 'test_helper'

class TestActionServer < Minitest::Test
  FIBONACCI = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
  PERIOD = RbROS2::Duration.new(5)

  def setup
    @name = "#{self.class.name.downcase}_#{name}"
    @node = RbROS2::Node.new(@name)
    @accepted = []
    @goals = []
  end

  def create_server(goal_response: :accept_and_execute, cancel_response: :accept, **options)
    RbROS2::Action.create_server(
      @node, FIBONACCI, @name,
      handle_goal: ->(goal_id, goal) { (@goals << [goal_id, goal]) && goal_response },
      handle_cancel: ->(_goal_handle) { cancel_response },
      handle_accepted: ->(goal_handle) { @accepted << goal_handle },
      **options
    )
  end

  def send_goal(client, order)
    future = client.async_send_goal(FIBONACCI::Goal.new(order: order))

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    future.get
  end

  def result_of(client, goal_handle)
    future = client.async_get_result(goal_handle)

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    future.get
  end

  def connected_client
    client = RbROS2::Action.create_client(@node, FIBONACCI, @name)

    assert client.wait_for_action_server(PERIOD)
    client
  end

  def test_goal_execution
    server = create_server
    client = connected_client
    goal_handle = send_goal(client, 4)
    server_handle = @accepted.first

    assert_same FIBONACCI, server.action_type
    assert_equal goal_handle.goal_id, server_handle.goal_id
    assert_equal [goal_handle.goal_id, FIBONACCI::Goal.new(order: 4)], @goals.first
    assert_equal 4, server_handle.goal.order
    assert_predicate server_handle, :executing?
    assert_predicate server_handle, :active?
    refute_predicate server_handle, :canceling?

    server_handle.succeed(sequence: [0, 1, 1, 2, 3])
    result = result_of(client, goal_handle)

    assert_equal :succeeded, result.code
    assert_equal [0, 1, 1, 2, 3], result.result.sequence
    refute_predicate server_handle, :active?
  end

  def test_rejected_goal
    create_server(goal_response: :reject)

    assert_nil send_goal(connected_client, 1)
    assert_empty @accepted
  end

  def test_deferred_goal_and_abort
    create_server(goal_response: :accept_and_defer)
    client = connected_client
    goal_handle = send_goal(client, 2)
    server_handle = @accepted.first

    refute_predicate server_handle, :executing?
    server_handle.execute

    assert_predicate server_handle, :executing?
    server_handle.abort(FIBONACCI::Result.new(sequence: [7]))

    assert_equal :aborted, result_of(client, goal_handle).code
  end

  def test_cancel_accepted
    create_server
    client = connected_client
    goal_handle = send_goal(client, 3)
    future = client.async_cancel_goal(goal_handle)

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    canceling = future.get.goals_canceling.map { |info| info.goal_id.uuid }

    assert_equal [goal_handle.goal_id], canceling
    server_handle = @accepted.first

    assert_predicate server_handle, :canceling?
    server_handle.canceled({})

    assert_equal :canceled, result_of(client, goal_handle).code
  end

  def test_cancel_rejected
    create_server(cancel_response: :reject)
    client = connected_client
    goal_handle = send_goal(client, 3)
    future = client.async_cancel_goal(goal_handle)

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    assert_empty future.get.goals_canceling
    refute_predicate @accepted.first, :canceling?
  end

  def test_feedback
    create_server
    received = []
    client = connected_client
    options = RbROS2::Action::SendGoalOptions.new(feedback_callback: ->(_h, feedback) { received << feedback })
    future = client.async_send_goal({ order: 2 }, options)
    RbROS2.spin_until_future_complete(@node, future, PERIOD)
    @accepted.first.publish_feedback(FIBONACCI::Feedback.new(sequence: [1, 2]))
    RbROS2.spin_some(@node) while received.empty?

    assert_equal [1, 2], received.first.sequence
  end

  def test_invalid_transition
    create_server
    send_goal(connected_client, 1)
    server_handle = @accepted.first
    server_handle.succeed({})

    assert_raises(RbROS2::Error) { server_handle.succeed({}) }
  end

  def test_invalid_callback_result
    create_server(goal_response: :maybe)
    client = connected_client
    client.async_send_goal({ order: 1 })

    assert_raises(ArgumentError) { RbROS2.spin_all(@node, PERIOD) }
  end

  def test_create_with_interfaces_options_and_group
    group = @node.create_callback_group(:mutually_exclusive)
    options = RbROS2::Action::ServerOptions.new
    server = RbROS2::Action.create_server(
      @node.node_base_interface, @node.node_clock_interface, @node.node_logging_interface,
      @node.node_waitables_interface, FIBONACCI.type_name, @name,
      handle_goal: ->(*) { :accept_and_execute }, handle_cancel: ->(*) { :accept },
      handle_accepted: ->(*) {}, options: options, group: group
    )

    assert_kind_of RbROS2::Action::Server, server
    assert_raises(ArgumentError) { RbROS2::Action.create_server(@node, handle_goal: nil, handle_cancel: nil, handle_accepted: nil) }
  end

  def test_waitable_api
    server = create_server
    client = connected_client
    ready = []
    server.on_ready { |count, entity| ready << [count, entity] }
    client.async_send_goal({ order: 1 })
    sleep 0.01 until ready.any? { |_count, entity| entity == :goal_service }

    assert_equal 0, server.number_of_ready_subscriptions
    assert_equal 1, server.number_of_ready_timers
    assert_equal 0, server.number_of_ready_clients
    assert_equal 0, server.number_of_ready_guard_conditions
    assert_equal 3, server.number_of_ready_services
    server.clear_on_ready_callback
    data = server.take_data_by_entity_id(:goal_service)

    assert_kind_of RbROS2::Action::WaitableData, data
    server.execute(data)

    assert_equal 1, @accepted.size
    assert_raises(ArgumentError) { server.take_data_by_entity_id(:nothing) }
  end

  def test_wait_set
    server = create_server
    client = connected_client
    wait_set = RbROS2::WaitSet.new(waitables: [server])
    client.async_send_goal({ order: 1 })
    result = wait_set.wait(PERIOD)

    assert_same server, result.next_ready_waitable
    server.execute(server.take_data)

    assert_equal 1, @accepted.size
  end

  def test_dropped_goal_handle_is_canceled
    RbROS2::Action.create_server(
      @node, FIBONACCI, @name,
      handle_goal: ->(*) { :accept_and_execute }, handle_cancel: ->(*) { :accept },
      handle_accepted: ->(*) {}
    ).then { |server| @server = server }
    client = connected_client
    goal_handle = send_goal(client, 1)
    future = client.async_get_result(goal_handle)
    GC.start until RbROS2.spin_until_future_complete(@node, future, RbROS2::Duration.new(0, 50_000_000)) == :success

    assert_equal :canceled, future.get.code
  end
end
