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
    # :method: parameter_overrides=
    # Sets <tt>NodeOptions::parameter_overrides</tt> (Array of RbROS2::Parameter or Hash name => value).

    ##
    # :method: append_parameter_override(name, value)
    # <tt>NodeOptions::append_parameter_override(name, value)</tt>.

    ##
    # :method: parameter_event_publisher_options
    # RbROS2::PublisherOptions (<tt>NodeOptions::parameter_event_publisher_options()</tt>).

    ##
    # :method: parameter_event_publisher_options=
    # Sets <tt>NodeOptions::parameter_event_publisher_options</tt>.

    ##
    # :method: use_global_arguments?
    # <tt>NodeOptions::use_global_arguments()</tt>.

    ##
    # :method: use_global_arguments=
    # Sets <tt>NodeOptions::use_global_arguments</tt>.

    ##
    # :method: enable_rosout?
    # <tt>NodeOptions::enable_rosout()</tt>.

    ##
    # :method: enable_rosout=
    # Sets <tt>NodeOptions::enable_rosout</tt>.

    ##
    # :method: use_intra_process_comms?
    # <tt>NodeOptions::use_intra_process_comms()</tt>.

    ##
    # :method: use_intra_process_comms=
    # Sets <tt>NodeOptions::use_intra_process_comms</tt>.

    ##
    # :method: enable_topic_statistics?
    # <tt>NodeOptions::enable_topic_statistics()</tt>.

    ##
    # :method: enable_topic_statistics=
    # Sets <tt>NodeOptions::enable_topic_statistics</tt>.

    ##
    # :method: start_parameter_services?
    # <tt>NodeOptions::start_parameter_services()</tt>.

    ##
    # :method: start_parameter_services=
    # Sets <tt>NodeOptions::start_parameter_services</tt>.

    ##
    # :method: start_parameter_event_publisher?
    # <tt>NodeOptions::start_parameter_event_publisher()</tt>.

    ##
    # :method: start_parameter_event_publisher=
    # Sets <tt>NodeOptions::start_parameter_event_publisher</tt>.

    ##
    # :method: use_clock_thread?
    # <tt>NodeOptions::use_clock_thread()</tt>.

    ##
    # :method: use_clock_thread=
    # Sets <tt>NodeOptions::use_clock_thread</tt>.

    ##
    # :method: enable_logger_service?
    # <tt>NodeOptions::enable_logger_service()</tt>.

    ##
    # :method: enable_logger_service=
    # Sets <tt>NodeOptions::enable_logger_service</tt>.

    ##
    # :method: allow_undeclared_parameters?
    # <tt>NodeOptions::allow_undeclared_parameters()</tt>.

    ##
    # :method: allow_undeclared_parameters=
    # Sets <tt>NodeOptions::allow_undeclared_parameters</tt>.

    ##
    # :method: automatically_declare_parameters_from_overrides?
    # <tt>NodeOptions::automatically_declare_parameters_from_overrides()</tt>.

    ##
    # :method: automatically_declare_parameters_from_overrides=
    # Sets <tt>NodeOptions::automatically_declare_parameters_from_overrides</tt>.

    ##
    # :method: clock_qos
    # RbROS2::QoS (<tt>NodeOptions::clock_qos()</tt>).

    ##
    # :method: clock_qos=
    # Sets <tt>NodeOptions::clock_qos</tt>.

    ##
    # :method: parameter_event_qos
    # RbROS2::QoS (<tt>NodeOptions::parameter_event_qos()</tt>).

    ##
    # :method: parameter_event_qos=
    # Sets <tt>NodeOptions::parameter_event_qos</tt>.

    ##
    # :method: rosout_qos
    # RbROS2::QoS (<tt>NodeOptions::rosout_qos()</tt>).

    ##
    # :method: rosout_qos=
    # Sets <tt>NodeOptions::rosout_qos</tt>.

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

  # Node API shared by RbROS2::Node and RbROS2::Lifecycle::LifecycleNode,
  # whose C++ classes (<tt>rclcpp::Node</tt>,
  # <tt>rclcpp_lifecycle::LifecycleNode</tt>) have the same member functions.
  # The method descriptions name <tt>Node::</tt>; the
  # <tt>LifecycleNode::</tt> member of the same name is called for a
  # lifecycle node.
  #
  # Native methods: +name+, +namespace+, +fully_qualified_name+, +logger+,
  # +clock+, +now+, +node_options+.
  module NodeMethods
    ##
    # :method: name
    # <tt>Node::get_name()</tt>.

    ##
    # :method: namespace
    # <tt>Node::get_namespace()</tt>.

    ##
    # :method: fully_qualified_name
    # <tt>Node::get_fully_qualified_name()</tt>.

    ##
    # :method: logger
    # RbROS2::Logger of the node (<tt>Node::get_logger()</tt>).

    ##
    # :method: clock
    # RbROS2::Clock of the node (<tt>Node::get_clock()</tt>).

    ##
    # :method: now
    # Current time of the node clock (<tt>Node::now()</tt>).

    ##
    # :method: node_options
    # RbROS2::NodeOptions (<tt>Node::get_node_options()</tt>).

    # Creates a publisher of +message_type+ (Message class or type name such
    # as <tt>'std_msgs/msg/String'</tt>) on +topic_name+.
    # +qos+ - RbROS2::QoS or Integer history depth.
    def create_publisher(message_type, topic_name, qos, options: nil)
      type = Message.resolve(message_type)
      native_create_publisher(type, type.type_name, topic_name, QoS.coerce(qos), options)
    end

    # Creates a subscription calling the block with each received message, or
    # with <tt>(message, message_info)</tt> when the block takes two arguments.
    def create_subscription(message_type, topic_name, qos, options: nil, &callback)
      raise ArgumentError, 'block required' unless callback

      type = Message.resolve(message_type)
      with_info = callback.arity == 2
      on_message = lambda do |(bytes, info)|
        message = type.deserialize(bytes)
        with_info ? callback.call(message, info) : callback.call(message)
      end
      native_create_subscription(type, type.type_name, topic_name, QoS.coerce(qos), options, on_message, with_info)
    end

    # Creates a publisher of serialized messages of +topic_type+ (type name)
    # (<tt>Node::create_generic_publisher</tt>).
    def create_generic_publisher(topic_name, topic_type, qos, options: nil)
      native_create_generic_publisher(GenericPublisher, topic_name, topic_type, QoS.coerce(qos), options)
    end

    # Creates a subscription calling the block with each RbROS2::SerializedMessage
    # (and RbROS2::MessageInfo for a two-argument block)
    # (<tt>Node::create_generic_subscription</tt>).
    def create_generic_subscription(topic_name, topic_type, qos, options: nil, &callback)
      raise ArgumentError, 'block required' unless callback

      with_info = callback.arity == 2
      on_message = ->((message, info)) { with_info ? callback.call(message, info) : callback.call(message) }
      native_create_generic_subscription(GenericSubscription, topic_name, topic_type, QoS.coerce(qos), options,
                                         on_message, with_info)
    end

    # Creates a steady-clock timer calling the block every +period+
    # (RbROS2::Duration); <tt>Node::create_wall_timer</tt>.
    # +group+ - RbROS2::CallbackGroup (+nil+ = default group).
    def create_wall_timer(period, autostart: true, group: nil, &callback)
      raise ArgumentError, 'block required' unless callback

      native_create_wall_timer(period, autostart, group, callback)
    end

    # Creates a service server for +service_type+ (ServiceDefinition class or
    # type name). The block receives <tt>(request, response)</tt> or
    # <tt>(request_id, request, response)</tt> and fills +response+, which is
    # then sent (<tt>Node::create_service</tt>).
    #
    # With <tt>defer_response: true</tt> the block receives
    # <tt>(request_id, request)</tt> or <tt>(service, request_id, request)</tt>
    # and no response is sent: answer later with Service#send_response
    # (the C++ deferred-response callbacks).
    def create_service(service_type, service_name, qos: ServicesQoS.new, group: nil, defer_response: false,
                       &callback)
      raise ArgumentError, 'block required' unless callback

      type = ServiceDefinition.resolve(service_type)
      service = nil
      on_request = request_callback(type, callback, defer_response) { service }
      service = native_create_service(type.native_type, service_name, qos, group, on_request)
      service.instance_variable_set(:@service_type, type)
      service
    end

    # Creates a service client for +service_type+ (<tt>Node::create_client</tt>).
    def create_client(service_type, service_name, qos: ServicesQoS.new, group: nil)
      type = ServiceDefinition.resolve(service_type)
      client = native_create_client(type.native_type, service_name, qos, group)
      client.instance_variable_set(:@service_type, type)
      client
    end

    # Creates a timer on the node clock (<tt>Node::create_timer</tt>).
    def create_timer(period, group: nil, &callback)
      raise ArgumentError, 'block required' unless callback

      native_create_timer(period, group, callback)
    end

    private

    def service_callback(type, callback)
      lambda do |(header, request_values)|
        request = type::Request.new(**request_values)
        response = type::Response.new
        args = callback.arity == 3 ? [RequestId.new(*header), request, response] : [request, response]
        callback.call(*args)
        response.to_h
      end
    end

    def request_callback(type, callback, deferred, &)
      deferred ? deferred_service_callback(type, callback, &) : service_callback(type, callback)
    end

    # Deferred response: the native side sends nothing when the callback
    # returns nil.
    def deferred_service_callback(type, callback, &service)
      lambda do |(header, request_values)|
        request = type::Request.new(**request_values)
        args = [RequestId.new(*header), request]
        args.unshift(service.call) if callback.arity == 3
        callback.call(*args)
        nil
      end
    end
  end

  # ROS 2 node (<tt>rclcpp::Node</tt>). Most methods come from
  # RbROS2::NodeMethods.
  #
  # Native methods: +sub_namespace+, +effective_namespace+,
  # <tt>create_sub_node(sub_namespace)</tt>.
  class Node
    include NodeMethods

    ##
    # :method: sub_namespace
    # <tt>Node::get_sub_namespace()</tt>.

    ##
    # :method: effective_namespace
    # <tt>Node::get_effective_namespace()</tt>.

    ##
    # :method: create_sub_node(sub_namespace)
    # RbROS2::Node in +sub_namespace+ sharing this node (<tt>Node::create_sub_node</tt>).

    # Creates a node named +name+ in +namespace+ with optional
    # RbROS2::NodeOptions. Requires RbROS2.init first.
    def initialize(name, namespace = '', options: nil)
      super()
      native_initialize(name, namespace, options)
    end

    # Creates a client of a service given by type name, sending requests
    # without callbacks (<tt>Node::create_generic_client</tt>).
    def create_generic_client(service_name, service_type, qos: ServicesQoS.new, group: nil)
      type = ServiceDefinition.resolve(service_type)
      client = native_create_generic_client(service_name, type.native_type, qos, group)
      client.instance_variable_set(:@service_type, type)
      client
    end
  end
end
