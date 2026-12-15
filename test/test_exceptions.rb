# frozen_string_literal: true

require 'test_helper'

class TestExceptions < Minitest::Test
  EX = RbROS2::Exceptions

  def setup
    @node = RbROS2::Node.new(name)
  end

  def test_hierarchy
    assert_operator EX::InvalidTopicNameError, :<, EX::NameValidationError
    assert_operator EX::NameValidationError, :<, RbROS2::Error
    assert_operator EX::RCLError, :<, RbROS2::Error
    assert_includes EX::RCLInvalidArgument.ancestors, EX::RCLErrorBase
    assert_includes RbROS2::UnsupportedEventTypeException.ancestors, EX::RCLErrorBase
    assert_operator RbROS2::GraphListener::NodeNotFoundError, :<, RbROS2::Error
  end

  def test_name_validation_error
    error = assert_raises(EX::InvalidNodeNameError) { RbROS2::Node.new('bad name') }

    assert_equal 'node name', error.name_type
    assert_equal 'bad name', error.name
    assert_equal 3, error.invalid_index
    assert_match(/alphanumerics/, error.error_msg)
  end

  def test_invalid_namespace
    assert_raises(EX::InvalidNamespaceError) { RbROS2::Node.new('ok', 'bad ns') }
  end

  def test_invalid_topic_name
    assert_raises(EX::InvalidTopicNameError) { @node.create_publisher('std_msgs/msg/String', 'bad topic', 10) }
  end

  def test_parameter_exceptions
    @node.declare_parameter('p', 1)

    assert_raises(EX::ParameterAlreadyDeclaredException) { @node.declare_parameter('p', 1) }
    assert_raises(EX::ParameterNotDeclaredException) { @node.get_parameter('missing') }
    @node.declare_parameter('ro', 1, descriptor: { read_only: true })

    assert_raises(EX::ParameterImmutableException) { @node.undeclare_parameter('ro') }
  end

  def test_invalid_parameter_type
    options = RbROS2::NodeOptions.new
    options.append_parameter_override('typed', 'text')
    node = RbROS2::Node.new('typed_node', options: options)

    assert_raises(EX::InvalidParameterTypeException) { node.declare_parameter('typed', :integer) }
  end

  def test_parameter_type_exception
    assert_raises(RbROS2::ParameterTypeException) { RbROS2::Parameter.new('x', 1).as_string }
  end

  def test_unknown_ros_args
    error = assert_raises(EX::UnknownROSArgsError) do
      RbROS2::Context.new.init(%w[prog --ros-args --bogus])
    end

    assert_equal ['--bogus'], error.unknown_ros_args
  end

  def test_rcl_error_fields
    error = assert_raises(EX::RCLInvalidROSArgsError) do
      capture_subprocess_io { RbROS2::Context.new.init(%w[prog --ros-args -r]) }
    end

    assert_kind_of Integer, error.ret
    assert_kind_of String, error.rcl_message
    assert_kind_of String, error.file
    assert_kind_of Integer, error.line
    assert_includes error.message, error.formatted_message
  end
end
