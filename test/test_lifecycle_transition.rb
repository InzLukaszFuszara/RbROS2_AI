# frozen_string_literal: true

require 'test_helper'

class TestLifecycleTransition < Minitest::Test
  State = RbROS2::Lifecycle::State
  Transition = RbROS2::Lifecycle::Transition

  def test_id_and_label
    transition = Transition.new(1, 'configure')

    assert_equal 1, transition.id
    assert_equal 'configure', transition.label
    assert_equal '', Transition.new(2).label
  end

  def test_start_and_goal_states
    transition = Transition.new(3, 'activate', State.new(2, 'inactive'), State.new(3, 'active'))

    assert_equal [2, 'inactive'], [transition.start_state.id, transition.start_state.label]
    assert_equal [3, 'active'], [transition.goal_state.id, transition.goal_state.label]
    assert_raises(ArgumentError) { Transition.new(3, 'activate', State.new(2, 'inactive')) }
  end

  def test_dup_copies
    copy = Transition.new(4, 'deactivate', State.new(3, 'active'), State.new(2, 'inactive')).dup

    assert_equal [4, 'deactivate', 'active'], [copy.id, copy.label, copy.start_state.label]
  end
end
