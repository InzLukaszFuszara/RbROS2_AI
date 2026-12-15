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

    # Creates a client of a service given by type name, sending requests
    # without callbacks (<tt>Node::create_generic_client</tt>).
    def create_generic_client(service_name, service_type, qos: ServicesQoS.new, group: nil)
      type = ServiceDefinition.resolve(service_type)
      client = native_create_generic_client(service_name, type.native_type, qos, group)
      client.instance_variable_set(:@service_type, type)
      client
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
end
