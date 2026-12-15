# frozen_string_literal: true

require 'test_helper'

class TestNodeOptions < Minitest::Test
  def setup
    @options = RbROS2::NodeOptions.new
  end

  def test_bool_option
    @options.enable_rosout = false

    refute_predicate @options, :enable_rosout?
  end

  def test_arguments
    @options.arguments = %w[--ros-args -r __node:=renamed]

    assert_equal %w[--ros-args -r __node:=renamed], @options.arguments
  end

  def test_clock_type
    @options.clock_type = :steady_time

    assert_equal :steady_time, @options.clock_type
  end

  def test_context
    assert_predicate @options.context, :valid?
  end
end

class TestNode < Minitest::Test
  def setup
    @node = RbROS2::Node.new(name, '/ns')
  end

  def test_names
    assert_equal name, @node.name
    assert_equal '/ns', @node.namespace
    assert_equal "/ns/#{name}", @node.fully_qualified_name
  end

  def test_options_arguments
    options = RbROS2::NodeOptions.new
    options.arguments = %w[--ros-args -r __node:=renamed]

    assert_equal 'renamed', RbROS2::Node.new('orig', options: options).name
  end

  def test_logger_and_clock
    assert_equal "ns.#{name}", @node.logger.name
    assert_equal :ros_time, @node.clock.clock_type
    assert_kind_of RbROS2::Time, @node.now
    refute_predicate @node.node_options, :use_intra_process_comms?
  end

  def test_sub_node
    sub = @node.create_sub_node('sub')

    assert_equal 'sub', sub.sub_namespace
    assert_equal '/ns/sub', sub.effective_namespace
  end

  def test_invalid_name
    assert_raises(RbROS2::Error) { RbROS2::Node.new('bad name') }
  end
end

class TestNodeOptionsQoS < Minitest::Test
  def test_qos_options
    options = RbROS2::NodeOptions.new
    options.rosout_qos = RbROS2::QoS.new(7)

    assert_equal 7, options.rosout_qos.depth
    assert_equal 1, options.clock_qos.depth
    assert_kind_of RbROS2::QoS, options.parameter_event_qos
  end
end
