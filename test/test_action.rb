# frozen_string_literal: true

require 'test_helper'

class TestAction < Minitest::Test
  def test_to_string
    id = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 255]

    assert_equal '00010203-0405-0607-0809-0a0b0c0d0eff', RbROS2::Action.to_string(id)
    assert_raises(ArgumentError) { RbROS2::Action.to_string([1, 2]) }
  end

  def test_goal_status_and_info
    status = RbROS2::Action::GoalStatus

    assert_equal 'action_msgs/msg/GoalStatus', status.type_name
    names = %i[UNKNOWN ACCEPTED EXECUTING CANCELING SUCCEEDED CANCELED ABORTED]

    assert_equal([0, 1, 2, 3, 4, 5, 6], names.map { |s| status.const_get(:"STATUS_#{s}") })
    assert_equal 16, RbROS2::Action::GoalInfo.new.goal_id.uuid.size
  end

  def test_default_action_status_qos
    qos = RbROS2::Action::DefaultActionStatusQoS.new

    assert_kind_of RbROS2::QoS, qos
    assert_equal :transient_local, qos.durability
    assert_equal :reliable, qos.reliability
    assert_equal 1, qos.depth
  end

  def test_server_options
    options = RbROS2::Action::ServerOptions.new

    assert_equal RbROS2::ServicesQoS.new.reliability, options.goal_service_qos.reliability
    assert_equal :transient_local, options.status_topic_qos.durability
    assert_in_delta 10.0, options.result_timeout.seconds
    options.feedback_topic_qos = RbROS2::QoS.new(3).best_effort
    options.result_timeout = RbROS2::Duration.new(2)

    assert_equal 3, options.feedback_topic_qos.depth
    assert_equal :best_effort, options.feedback_topic_qos.reliability
    assert_in_delta 2.0, options.result_timeout.seconds
  end

  def test_client_options
    options = RbROS2::Action::ClientOptions.new
    options.cancel_service_qos = RbROS2::QoS.new(7)

    assert_equal 7, options.cancel_service_qos.depth
    %i[goal_service_qos result_service_qos feedback_topic_qos status_topic_qos].each do |attribute|
      assert_kind_of RbROS2::QoS, options.public_send(attribute)
    end
  end

  def test_exceptions
    assert_operator RbROS2::Action::Exceptions::UnknownGoalHandleError, :<, RbROS2::Error
    assert_operator RbROS2::Action::Exceptions::UnawareGoalHandleError, :<, RbROS2::Error
  end

  def test_send_goal_options
    callback = ->(_handle) {}
    options = RbROS2::Action::SendGoalOptions.new(goal_response_callback: callback)

    assert_same callback, options.goal_response_callback
    assert_nil options.feedback_callback
    assert_same RbROS2::Action::SendGoalOptions, RbROS2::Action::Client::SendGoalOptions
    assert_same RbROS2::Action::SendGoalOptions, RbROS2::Action::GenericClient::SendGoalOptions
  end
end
