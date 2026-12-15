# frozen_string_literal: true

require 'test_helper'

class TestActionDefinition < Minitest::Test
  TYPE = 'example_interfaces/action/Fibonacci'

  def test_load_and_resolve
    fibonacci = RbROS2::ActionDefinition.load(TYPE)

    assert_same fibonacci, RbROS2::ActionDefinition.resolve(TYPE)
    assert_same fibonacci, RbROS2::ActionDefinition.resolve(fibonacci)
    assert_equal TYPE, fibonacci.type_name
    assert_equal TYPE, fibonacci.to_s
    assert_equal TYPE, fibonacci.native_type.name
    assert_kind_of RbROS2::ActionType, fibonacci.native_type
  end

  def test_message_classes
    fibonacci = RbROS2::ActionDefinition.load(TYPE)

    assert_equal "#{TYPE}_Goal", fibonacci::Goal.type_name
    assert_equal "#{TYPE}_Result", fibonacci::Result.type_name
    assert_equal "#{TYPE}_Feedback", fibonacci::Feedback.type_name
    assert_equal 3, fibonacci::Goal.new(order: 3).order
    assert_empty fibonacci::Result.new.sequence
  end

  def test_unknown_type
    assert_raises(RbROS2::Error) { RbROS2::ActionDefinition.load('example_interfaces/action/Nothing') }
  end
end
