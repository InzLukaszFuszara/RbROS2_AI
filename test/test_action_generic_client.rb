# frozen_string_literal: true

require 'test_helper'

class TestActionGenericClient < Minitest::Test
  TYPE = 'example_interfaces/action/Fibonacci'
  FIBONACCI = RbROS2::ActionDefinition.load(TYPE)
  SEND_GOAL_REQUEST = RbROS2::Message.load("#{TYPE}_SendGoal_Request")
  PERIOD = RbROS2::Duration.new(5)

  def setup
    @name = "#{self.class.name.downcase}_#{name}"
    @node = RbROS2::Node.new(@name)
    @goals = []
    @server = RbROS2::Action.create_server(
      @node, FIBONACCI, @name,
      handle_goal: ->(goal_id, goal) { (@goals << [goal_id, goal]) && :accept_and_execute },
      handle_cancel: ->(_goal_handle) { :accept },
      handle_accepted: ->(goal_handle) { goal_handle.succeed(sequence: [goal_handle.goal.order]) }
    )
    @client = RbROS2::Action.create_generic_client(@node, @name, TYPE)

    assert @client.wait_for_action_server(PERIOD)
  end

  def spin(future)
    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    future.get
  end

  def test_goal_and_result
    results = []
    options = RbROS2::Action::GenericClient::SendGoalOptions.new(result_callback: ->(r) { results << r })
    goal_handle = spin(@client.async_send_goal({ order: 6 }, options))
    RbROS2.spin_some(@node) while results.empty?

    assert_same FIBONACCI, @client.action_type
    assert_equal [6], results.first.result.sequence
    assert_equal :succeeded, results.first.code
    # As in rclcpp, a goal is forgotten once its result has arrived.
    assert_raises(RbROS2::Action::Exceptions::UnknownGoalHandleError) { @client.async_get_result(goal_handle) }
  end

  def test_goal_request_with_own_goal_id
    goal_id = Array.new(16) { |i| i + 1 }
    request = SEND_GOAL_REQUEST.new(goal_id: { uuid: goal_id }, goal: { order: 2 })
    goal_handle = spin(@client.async_send_goal(request))

    assert_equal goal_id, goal_handle.goal_id
    assert_equal [goal_id, FIBONACCI::Goal.new(order: 2)], @goals.first
  end

  def test_create_with_interfaces
    client = RbROS2::Action.create_generic_client(
      @node.node_base_interface, @node.node_graph_interface, @node.node_logging_interface,
      @node.node_waitables_interface, @name, TYPE, options: RbROS2::Action::ClientOptions.new
    )

    assert_kind_of RbROS2::Action::GenericClient, client
    assert client.wait_for_action_server(PERIOD)
    assert_raises(ArgumentError) { RbROS2::Action.create_generic_client(@node, @name) }
  end

  def test_cancel_and_stop_callbacks
    goal_handle = spin(@client.async_send_goal({ order: 1 }))
    @client.stop_callbacks(goal_handle)

    assert_equal 0, spin(@client.async_cancel_all_goals).return_code
    assert_kind_of Integer, @client.number_of_ready_clients
  end
end
