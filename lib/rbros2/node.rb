# frozen_string_literal: true

module RbROS2
  # Options used to create a node (<tt>rclcpp::NodeOptions</tt>).
  #
  # Native accessors: +context+, +arguments+, +clock_type+ and boolean
  # <tt>option?</tt> / <tt>option=</tt> pairs for +use_global_arguments+,
  # +enable_rosout+, +use_intra_process_comms+, +enable_topic_statistics+,
  # +start_parameter_services+, +start_parameter_event_publisher+,
  # +use_clock_thread+, +enable_logger_service+, +allow_undeclared_parameters+,
  # +automatically_declare_parameters_from_overrides+; RbROS2::QoS accessors
  # +clock_qos+, +parameter_event_qos+, +rosout_qos+ (with <tt>=</tt>).
  class NodeOptions
    ##
    # :method: context
    # <tt>NodeOptions::context()</tt> -> RbROS2::Context.

    ##
    # :method: context=
    # <tt>NodeOptions::context(context)</tt>.

    ##
    # :method: arguments
    # <tt>NodeOptions::arguments()</tt> -> Array<String>.

    ##
    # :method: arguments=
    # <tt>NodeOptions::arguments(args)</tt>.

    ##
    # :method: clock_type
    # <tt>NodeOptions::clock_type()</tt> -> Symbol.

    ##
    # :method: clock_type=
    # <tt>NodeOptions::clock_type(type)</tt>.
  end

  # ROS 2 node (<tt>rclcpp::Node</tt>).
  #
  # Native methods: +name+, +namespace+, +fully_qualified_name+, +logger+,
  # +clock+, +now+, +node_options+, +sub_namespace+, +effective_namespace+,
  # <tt>create_sub_node(sub_namespace)</tt>.
  class Node
    # Creates a node named +name+ in +namespace+ with optional
    # RbROS2::NodeOptions. Requires RbROS2.init first.
    def initialize(name, namespace = '', options: nil)
      super()
      native_initialize(name, namespace, options)
    end

    # Creates a publisher of +message_type+ (Message class or type name such
    # as <tt>'std_msgs/msg/String'</tt>) on +topic_name+.
    # +qos+ - RbROS2::QoS or Integer history depth.
    def create_publisher(message_type, topic_name, qos, options: nil)
      type = Message.resolve(message_type)
      native_create_publisher(type, type.type_name, topic_name, QoS.coerce(qos), options)
    end

    # Creates a subscription calling the block with each received message.
    def create_subscription(message_type, topic_name, qos, options: nil, &callback)
      raise ArgumentError, 'block required' unless callback

      type = Message.resolve(message_type)
      on_message = ->(bytes) { callback.call(type.deserialize(bytes)) }
      native_create_subscription(type, type.type_name, topic_name, QoS.coerce(qos), options, on_message)
    end

    # Creates a steady-clock timer calling the block every +period+
    # (RbROS2::Duration); <tt>Node::create_wall_timer</tt>.
    def create_wall_timer(period, autostart: true, &callback)
      raise ArgumentError, 'block required' unless callback

      native_create_wall_timer(period, autostart, callback)
    end

    # Creates a timer on the node clock (<tt>Node::create_timer</tt>).
    def create_timer(period, &callback)
      raise ArgumentError, 'block required' unless callback

      native_create_timer(period, callback)
    end
  end
end
