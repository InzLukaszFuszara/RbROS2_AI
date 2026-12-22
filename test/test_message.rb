# frozen_string_literal: true

require 'test_helper'

class TestMessage < Minitest::Test
  def test_load_and_defaults
    klass = RbROS2::Message.load('std_msgs/msg/String')

    assert_same klass, RbROS2::Message.resolve('std_msgs/msg/String')
    assert_equal 'std_msgs/msg/String', klass.type_name
    assert_equal({ data: '' }, klass.new.to_h)
  end

  def test_nested_round_trip
    header = RbROS2::Message.load('std_msgs/msg/Header')
    msg = header.new(frame_id: 'map', stamp: { sec: 5, nanosec: 7 })

    assert_equal 5, msg.stamp.sec
    assert_equal msg, header.deserialize(msg.serialize)
  end

  def test_arrays_round_trip
    klass = RbROS2::Message.load('rcl_interfaces/msg/ParameterValue')
    msg = klass.new(bool_array_value: [true, false], byte_array_value: [0, 255],
                    double_array_value: [1.5], string_array_value: %w[a b])

    assert_equal msg.to_h, klass.deserialize(msg.serialize).to_h
  end

  def test_message_sequence
    klass = RbROS2::Message.load('std_msgs/msg/Int32MultiArray')
    msg = klass.new(layout: { dim: [{ label: 'x', size: 2, stride: 2 }] }, data: [1, -2])

    assert_equal 'x', klass.deserialize(msg.serialize).layout.dim.first.label
  end

  def test_fixed_array
    klass = RbROS2::Message.load('unique_identifier_msgs/msg/UUID')

    assert_equal Array.new(16, 0), klass.new.uuid
    assert_raises(ArgumentError) { klass.new(uuid: [1]).serialize }
  end

  def test_errors
    klass = RbROS2::Message.load('std_msgs/msg/Int8')

    assert_raises(ArgumentError) { klass.new(bogus: 1) }
    assert_raises(RangeError) { klass.new(data: 300).serialize }
    assert_raises(RbROS2::Error) { RbROS2::Message.load('no_pkg/msg/Missing') }
  end

  def test_utf8_string_round_trip
    klass = RbROS2::Message.load('std_msgs/msg/String')
    msg = klass.new(data: 'Zażółć gęślą jaźń ✓')

    assert_equal 'Zażółć gęślą jaźń ✓', klass.deserialize(msg.serialize).data
  end

  def test_accessors_and_equality
    klass = RbROS2::Message.load('std_msgs/msg/Header')
    first = klass.new(frame_id: 'a')
    second = klass.new(frame_id: 'a')

    assert_equal first, second
    assert_equal first.hash, second.hash
    second.frame_id = 'b'

    refute_equal first, second
    assert_equal 'b', second.to_h[:frame_id]
  end
end
