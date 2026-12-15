# frozen_string_literal: true

require 'test_helper'

class TestLifecycleState < Minitest::Test
  State = RbROS2::Lifecycle::State

  def test_id_and_label
    state = State.new(3, 'active')

    assert_equal 3, state.id
    assert_equal 'active', state.label
  end

  def test_default_state_is_unknown
    state = State.new

    assert_equal [0, 'unknown'], [state.id, state.label]
  end

  def test_invalid_arguments
    assert_raises(ArgumentError) { State.new(1) }
    assert_raises(ArgumentError) { State.new(nil, 'label') }
    assert_raises(RbROS2::Error) { State.new(1, '') }
  end

  def test_dup_copies
    state = State.new(2, 'inactive')
    copy = state.dup

    refute_same state, copy
    assert_equal [2, 'inactive'], [copy.id, copy.label]
  end
end
