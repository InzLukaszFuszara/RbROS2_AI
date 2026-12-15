# frozen_string_literal: true

require 'test_helper'

class TestActionClient < Minitest::Test
  FIBONACCI = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
  PERIOD = RbROS2::Duration.new(5)
  SHORT = RbROS2::Duration.new(0, 100_000_000)

  def setup
    @name = "#{self.class.name.downcase}_#{name}"
    @node = RbROS2::Node.new(@name)
    @accepted = []
    @server = RbROS2::Action.create_server(
      @node, FIBONACCI, @name,
      handle_goal: ->(_id, goal) { goal.order.positive? ? :accept_and_execute : :reject },
      handle_cancel: ->(_goal_handle) { :accept },
      handle_accepted: ->(goal_handle) { @accepted << goal_handle }
    )
    @client = RbROS2::Action.create_client(@node, FIBONACCI, @name)

    assert @client.wait_for_action_server(PERIOD)
  end

  def spin(future)
    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    future.get
  end

  def test_send_goal_with_callbacks
    events = []
    options = RbROS2::Action::Client::SendGoalOptions.new(
      goal_response_callback: ->(goal_handle) { events << [:response, goal_handle] },
      feedback_callback: ->(goal_handle, feedback) { events << [:feedback, goal_handle, feedback.sequence] },
      result_callback: ->(result) { events << [:result, result] }
    )
    goal_handle = spin(@client.async_send_goal(FIBONACCI::Goal.new(order: 2), options))

    assert_equal :response, events.first.first
    assert_equal goal_handle.goal_id, events.first.last.goal_id
    assert_predicate goal_handle, :feedback_aware?
    assert_predicate goal_handle, :result_aware?
    assert_kind_of RbROS2::Time, goal_handle.goal_stamp
    @accepted.first.publish_feedback(sequence: [0, 1])
    @accepted.first.succeed(sequence: [0, 1, 1])
    RbROS2.spin_some(@node) until events.any? { |event| event.first == :result }

    assert_includes events, [:feedback, events.find { |e| e.first == :feedback }[1], [0, 1]]
    result = events.last.last

    assert_equal [goal_handle.goal_id, :succeeded], [result.goal_id, result.code]
    assert_equal [0, 1, 1], result.result.sequence
  end

  def test_rejected_goal
    responses = []
    options = RbROS2::Action::SendGoalOptions.new(goal_response_callback: ->(goal_handle) { responses << goal_handle })

    assert_nil spin(@client.async_send_goal({ order: 0 }, options))
    assert_equal [nil], responses
  end

  def test_result_with_block_and_status
    goal_handle = spin(@client.async_send_goal({ order: 1 }))

    assert_equal RbROS2::Action::GoalStatus::STATUS_ACCEPTED, goal_handle.status
    refute_predicate goal_handle, :feedback_aware?
    refute_predicate goal_handle, :result_aware?
    results = []
    future = @client.async_get_result(goal_handle) { |result| results << result.code }

    assert_predicate goal_handle, :result_aware?
    @accepted.first.abort({})

    assert_equal :aborted, spin(future).code
    assert_equal [:aborted], results
    RbROS2.spin_some(@node) until goal_handle.status == RbROS2::Action::GoalStatus::STATUS_ABORTED
  end

  def test_cancel_with_block
    goal_handle = spin(@client.async_send_goal({ order: 1 }))
    responses = []
    response = spin(@client.async_cancel_goal(goal_handle) { |r| responses << r })

    assert_equal 0, response.return_code
    assert_equal [response], responses
  end

  def test_cancel_all_and_before
    spin(@client.async_send_goal({ order: 1 }))
    spin(@client.async_send_goal({ order: 2 }))

    assert_empty spin(@client.async_cancel_goals_before(RbROS2::Time.new(1, 0, :ros_time))).goals_canceling
    assert_equal 2, spin(@client.async_cancel_all_goals).goals_canceling.size
  end

  def test_stop_callbacks
    feedback = []
    options = RbROS2::Action::SendGoalOptions.new(feedback_callback: ->(_handle, f) { feedback << f })
    goal_handle = spin(@client.async_send_goal({ order: 1 }, options))
    @client.stop_callbacks(goal_handle)

    refute_predicate goal_handle, :feedback_aware?
    @client.stop_callbacks(goal_handle.goal_id)
    @accepted.first.publish_feedback(sequence: [1])
    RbROS2.spin_all(@node, SHORT)

    assert_empty feedback
  end

  def test_unknown_goal_handle
    goal_handle = spin(@client.async_send_goal({ order: 1 }))
    other = RbROS2::Action.create_client(@node, FIBONACCI, @name)

    assert_raises(RbROS2::Action::Exceptions::UnknownGoalHandleError) { other.async_get_result(goal_handle) }
    assert_raises(RbROS2::Action::Exceptions::UnknownGoalHandleError) { other.async_cancel_goal(goal_handle) }
  end

  def test_server_availability
    assert_predicate @client, :action_server_is_ready?
    missing = RbROS2::Action.create_client(@node, FIBONACCI, "#{@name}_missing")

    refute_predicate missing, :action_server_is_ready?
    refute missing.wait_for_action_server(SHORT)
    assert_same FIBONACCI, missing.action_type
  end

  def test_create_with_interfaces
    client = RbROS2::Action.create_client(
      @node.node_base_interface, @node.node_graph_interface, @node.node_logging_interface,
      @node.node_waitables_interface, FIBONACCI, @name,
      group: @node.create_callback_group(:reentrant), options: RbROS2::Action::ClientOptions.new
    )

    assert client.wait_for_action_server(PERIOD)
    assert_kind_of RbROS2::Action::Client, client
  end

  def test_waitable_api
    ready = []
    @client.on_ready { |count, entity| ready << [count, entity] }
    @client.async_send_goal({ order: 1 })
    RbROS2.spin_some(@node) until ready.any? { |_count, entity| entity == :goal_client }
    @client.clear_on_ready_callback

    assert_equal 2, @client.number_of_ready_subscriptions
    assert_equal 3, @client.number_of_ready_clients
    assert_equal 0, @client.number_of_ready_timers
    assert_equal 0, @client.number_of_ready_services
    assert_equal 0, @client.number_of_ready_guard_conditions
    assert_kind_of RbROS2::Action::WaitableData, @client.take_data_by_entity_id(:goal_client)
  end

  def test_wait_set
    # A client of a node that is not spun: the wait set has exclusive use of it.
    client = RbROS2::Action.create_client(RbROS2::Node.new("#{@name}_waiting"), FIBONACCI, @name)
    wait_set = RbROS2::WaitSet.new(waitables: [client])
    RbROS2.spin_some(@node) until client.action_server_is_ready?
    future = client.async_send_goal({ order: 1 })
    RbROS2.spin_some(@node) while @accepted.empty?

    # Status, feedback or the goal response may be ready first;
    # next_ready_waitable checks readiness (Waitable::is_ready).
    until future.wait_for(RbROS2::Duration.new(0)) == :ready
      assert_same client, wait_set.wait(PERIOD).next_ready_waitable
      client.execute(client.take_data)
    end

    assert_kind_of RbROS2::Action::ClientGoalHandle, future.get
  end
end
