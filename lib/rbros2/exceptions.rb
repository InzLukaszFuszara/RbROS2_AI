# frozen_string_literal: true

module RbROS2
  # Exceptions thrown by +rclcpp+ (<tt>rclcpp::exceptions</tt>). Every C++
  # exception crossing into Ruby is raised as the class of the same name;
  # all of them are subclasses of RbROS2::Error, so <tt>rescue RbROS2::Error</tt>
  # catches every +rclcpp+ failure. Other C++ exceptions are raised as
  # RbROS2::Error itself.
  module Exceptions
    # Fields of <tt>rclcpp::exceptions::RCLErrorBase</tt>, the base of errors
    # created from an +rcl+ return code. Included by RCLError, RCLBadAlloc,
    # RCLInvalidArgument, RCLInvalidROSArgsError and
    # RbROS2::UnsupportedEventTypeException (C++ multiple inheritance).
    module RCLErrorBase
      # +rcl+ return code (<tt>RCLErrorBase::ret</tt>), Integer.
      attr_reader :ret
      # +rcl+ error message (<tt>RCLErrorBase::message</tt>; named so because
      # Exception#message is the full <tt>what()</tt> text).
      attr_reader :rcl_message
      # Source file reported by +rcl+ (<tt>RCLErrorBase::file</tt>).
      attr_reader :file
      # Source line reported by +rcl+ (<tt>RCLErrorBase::line</tt>), Integer.
      attr_reader :line
      # Formatted +rcl+ error (<tt>RCLErrorBase::formatted_message</tt>).
      attr_reader :formatted_message
    end

    # Invalid name of any kind (<tt>rclcpp::exceptions::NameValidationError</tt>).
    class NameValidationError < RbROS2::Error
      # Kind of the name, e.g. <tt>"node name"</tt> (<tt>name_type</tt>).
      attr_reader :name_type
      # The invalid name (<tt>name</tt>).
      attr_reader :name
      # Validation message (<tt>error_msg</tt>).
      attr_reader :error_msg
      # Index of the first invalid character (<tt>invalid_index</tt>).
      attr_reader :invalid_index
    end

    # Invalid node name (<tt>rclcpp::exceptions::InvalidNodeNameError</tt>).
    class InvalidNodeNameError < NameValidationError; end

    # Invalid namespace (<tt>rclcpp::exceptions::InvalidNamespaceError</tt>).
    class InvalidNamespaceError < NameValidationError; end

    # Invalid topic name (<tt>rclcpp::exceptions::InvalidTopicNameError</tt>).
    class InvalidTopicNameError < NameValidationError; end

    # Invalid service name (<tt>rclcpp::exceptions::InvalidServiceNameError</tt>).
    class InvalidServiceNameError < NameValidationError; end

    # Node handle is invalid (<tt>rclcpp::exceptions::InvalidNodeError</tt>).
    class InvalidNodeError < RbROS2::Error; end

    # Feature not implemented (<tt>rclcpp::exceptions::UnimplementedError</tt>).
    class UnimplementedError < RbROS2::Error; end

    # Generic +rcl+ error (<tt>rclcpp::exceptions::RCLError</tt>).
    class RCLError < RbROS2::Error
      include RCLErrorBase
    end

    # +rcl+ allocation failure (<tt>rclcpp::exceptions::RCLBadAlloc</tt>).
    class RCLBadAlloc < RbROS2::Error
      include RCLErrorBase
    end

    # +rcl+ invalid argument (<tt>rclcpp::exceptions::RCLInvalidArgument</tt>).
    class RCLInvalidArgument < RbROS2::Error
      include RCLErrorBase
    end

    # Invalid ROS arguments (<tt>rclcpp::exceptions::RCLInvalidROSArgsError</tt>).
    class RCLInvalidROSArgsError < RbROS2::Error
      include RCLErrorBase
    end

    # Unknown ROS arguments (<tt>rclcpp::exceptions::UnknownROSArgsError</tt>).
    class UnknownROSArgsError < RbROS2::Error
      # The unknown arguments (<tt>unknown_ros_args</tt>), Array<String>.
      attr_reader :unknown_ros_args
    end

    # Unknown message/service type (<tt>rclcpp::exceptions::UnknownTypeError</tt>).
    class UnknownTypeError < RbROS2::Error; end

    # Invalid event (<tt>rclcpp::exceptions::InvalidEventError</tt>).
    class InvalidEventError < RbROS2::Error; end

    # Event not registered (<tt>rclcpp::exceptions::EventNotRegisteredError</tt>).
    class EventNotRegisteredError < RbROS2::Error; end

    # Callback group without node (<tt>rclcpp::exceptions::MissingGroupNodeException</tt>).
    class MissingGroupNodeException < RbROS2::Error; end

    # Invalid parameters (<tt>rclcpp::exceptions::InvalidParametersException</tt>).
    class InvalidParametersException < RbROS2::Error; end

    # Parameter value rejected (<tt>rclcpp::exceptions::InvalidParameterValueException</tt>).
    class InvalidParameterValueException < RbROS2::Error; end

    # Parameter type rejected (<tt>rclcpp::exceptions::InvalidParameterTypeException</tt>).
    class InvalidParameterTypeException < RbROS2::Error; end

    # Statically typed parameter declared without a value
    # (<tt>rclcpp::exceptions::UninitializedStaticallyTypedParameterException</tt>).
    class UninitializedStaticallyTypedParameterException < RbROS2::Error; end

    # Parameter declared twice (<tt>rclcpp::exceptions::ParameterAlreadyDeclaredException</tt>).
    class ParameterAlreadyDeclaredException < RbROS2::Error; end

    # Parameter not declared (<tt>rclcpp::exceptions::ParameterNotDeclaredException</tt>).
    class ParameterNotDeclaredException < RbROS2::Error; end

    # Read-only parameter changed (<tt>rclcpp::exceptions::ParameterImmutableException</tt>).
    class ParameterImmutableException < RbROS2::Error; end

    # Parameters changed inside a set-parameters callback
    # (<tt>rclcpp::exceptions::ParameterModifiedInCallbackException</tt>).
    class ParameterModifiedInCallbackException < RbROS2::Error; end

    # Parameter read before initialization
    # (<tt>rclcpp::exceptions::ParameterUninitializedException</tt>).
    class ParameterUninitializedException < RbROS2::Error; end

    # QoS overrides rejected (<tt>rclcpp::exceptions::InvalidQosOverridesException</tt>).
    class InvalidQosOverridesException < RbROS2::Error; end

    # QoS compatibility check failed (<tt>rclcpp::exceptions::QoSCheckCompatibleException</tt>).
    class QoSCheckCompatibleException < RbROS2::Error; end
  end

  # QoS event type not supported by the middleware
  # (<tt>rclcpp::UnsupportedEventTypeException</tt>).
  class UnsupportedEventTypeException < Error
    include Exceptions::RCLErrorBase
  end

  # Parameter value of another type requested (<tt>rclcpp::ParameterTypeException</tt>).
  class ParameterTypeException < Error; end

  # Errors of the graph listener thread (<tt>rclcpp::graph_listener</tt>).
  module GraphListener
    # Graph listener already shut down (<tt>GraphListenerShutdownError</tt>).
    class GraphListenerShutdownError < RbROS2::Error; end

    # Node added twice (<tt>NodeAlreadyAddedError</tt>).
    class NodeAlreadyAddedError < RbROS2::Error; end

    # Node not found (<tt>NodeNotFoundError</tt>).
    class NodeNotFoundError < RbROS2::Error; end
  end
end
