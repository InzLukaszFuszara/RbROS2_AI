# frozen_string_literal: true

module RbROS2
  # Node interfaces (<tt>rclcpp::node_interfaces</tt>), obtained with
  # <tt>Node#node_*_interface</tt>. An interface object keeps its node alive.
  module NodeMethods
    ##
    # :method: node_base_interface
    # <tt>Node::get_node_base_interface()</tt> -> RbROS2::NodeBaseInterface.

    ##
    # :method: node_clock_interface
    # <tt>Node::get_node_clock_interface()</tt> -> RbROS2::NodeClockInterface.

    ##
    # :method: node_graph_interface
    # <tt>Node::get_node_graph_interface()</tt> -> RbROS2::NodeGraphInterface.

    ##
    # :method: node_logging_interface
    # <tt>Node::get_node_logging_interface()</tt> -> RbROS2::NodeLoggingInterface.

    ##
    # :method: node_timers_interface
    # <tt>Node::get_node_timers_interface()</tt> -> RbROS2::NodeTimersInterface.

    ##
    # :method: node_topics_interface
    # <tt>Node::get_node_topics_interface()</tt> -> RbROS2::NodeTopicsInterface.

    ##
    # :method: node_services_interface
    # <tt>Node::get_node_services_interface()</tt> -> RbROS2::NodeServicesInterface.

    ##
    # :method: node_parameters_interface
    # <tt>Node::get_node_parameters_interface()</tt> -> RbROS2::NodeParametersInterface.

    ##
    # :method: node_time_source_interface
    # <tt>Node::get_node_time_source_interface()</tt> -> RbROS2::NodeTimeSourceInterface.

    ##
    # :method: node_waitables_interface
    # <tt>Node::get_node_waitables_interface()</tt> -> RbROS2::NodeWaitablesInterface.
  end

  # <tt>rclcpp::node_interfaces::NodeBaseInterface</tt>.
  #
  # Native methods: +name+, +namespace+, +fully_qualified_name+, +context+,
  # +default_callback_group+, <tt>callback_group_in_node?(group)</tt>,
  # +associated_with_executor_atomic?+, +shared_notify_guard_condition+,
  # +trigger_notify_guard_condition+, <tt>use_intra_process_default?</tt>,
  # <tt>enable_topic_statistics_default?</tt>.
  class NodeBaseInterface
    ##
    # :method: name
    # <tt>get_name()</tt>.

    ##
    # :method: namespace
    # <tt>get_namespace()</tt>.

    ##
    # :method: fully_qualified_name
    # <tt>get_fully_qualified_name()</tt>.

    ##
    # :method: context
    # <tt>get_context()</tt> -> RbROS2::Context.

    ##
    # :method: default_callback_group
    # <tt>get_default_callback_group()</tt> -> RbROS2::CallbackGroup.

    ##
    # :method: callback_group_in_node?(group)
    # <tt>callback_group_in_node(group)</tt>.

    ##
    # :method: associated_with_executor_atomic?
    # Current value of <tt>get_associated_with_executor_atomic()</tt>
    # (true while the node is added to an executor).

    ##
    # :method: shared_notify_guard_condition
    # <tt>get_shared_notify_guard_condition()</tt> -> RbROS2::GuardCondition
    # (also <tt>get_notify_guard_condition()</tt>).

    ##
    # :method: trigger_notify_guard_condition
    # <tt>trigger_notify_guard_condition()</tt>.

    ##
    # :method: use_intra_process_default?
    # <tt>get_use_intra_process_default()</tt>.

    ##
    # :method: enable_topic_statistics_default?
    # <tt>get_enable_topic_statistics_default()</tt>.

    # <tt>create_callback_group(group_type, automatically_add_to_executor_with_node)</tt>;
    # +type+ is +:mutually_exclusive+ or +:reentrant+.
    def create_callback_group(type, automatically_add_to_executor_with_node: true)
      native_create_callback_group(type, automatically_add_to_executor_with_node)
    end

    # <tt>for_each_callback_group(func)</tt>: yields every RbROS2::CallbackGroup
    # of the node.
    def for_each_callback_group(&)
      raise ArgumentError, 'block required' unless block_given?

      native_callback_groups.each(&)
      nil
    end

    # <tt>resolve_topic_or_service_name(name, is_service, only_expand)</tt>.
    def resolve_topic_or_service_name(name, is_service, only_expand: false)
      native_resolve_topic_or_service_name(name, is_service, only_expand)
    end
  end

  # <tt>rclcpp::node_interfaces::NodeClockInterface</tt>.
  class NodeClockInterface
    ##
    # :method: clock
    # <tt>get_clock()</tt> -> RbROS2::Clock.
  end

  # <tt>rclcpp::node_interfaces::NodeGraphInterface</tt>: the graph queries of
  # RbROS2::Node (same names: +node_names+, +count_publishers+, +graph_event+,
  # +wait_for_graph_change+, ...) plus +notify_graph_change+,
  # +notify_shutdown+ and +count_graph_users+. Without a context,
  # +wait_for_graph_change+ waits for the event or the timeout only.
  class NodeGraphInterface
    ##
    # :method: node_names
    # <tt>get_node_names()</tt>.

    ##
    # :method: service_names_and_types
    # <tt>get_service_names_and_types()</tt> -> Hash.

    ##
    # :method: get_service_names_and_types_by_node(node_name, namespace)
    # <tt>get_service_names_and_types_by_node</tt>.

    ##
    # :method: get_client_names_and_types_by_node(node_name, namespace)
    # <tt>get_client_names_and_types_by_node</tt>.

    ##
    # :method: get_publisher_names_and_types_by_node(node_name, namespace)
    # <tt>get_publisher_names_and_types_by_node</tt>.

    ##
    # :method: get_subscriber_names_and_types_by_node(node_name, namespace)
    # <tt>get_subscriber_names_and_types_by_node</tt>.

    ##
    # :method: node_names_and_namespaces
    # <tt>get_node_names_and_namespaces()</tt>.

    ##
    # :method: node_names_with_enclaves
    # <tt>get_node_names_with_enclaves()</tt>.

    ##
    # :method: count_publishers(topic_name)
    # <tt>count_publishers</tt>.

    ##
    # :method: count_subscribers(topic_name)
    # <tt>count_subscribers</tt>.

    ##
    # :method: count_clients(service_name)
    # <tt>count_clients</tt>.

    ##
    # :method: count_services(service_name)
    # <tt>count_services</tt>.

    ##
    # :method: graph_event
    # <tt>get_graph_event()</tt> -> RbROS2::Event.

    ##
    # :method: wait_for_graph_change(event, timeout)
    # <tt>wait_for_graph_change(event, timeout)</tt>.

    ##
    # :method: notify_graph_change
    # <tt>notify_graph_change()</tt>: sets all graph events.

    ##
    # :method: notify_shutdown
    # <tt>notify_shutdown()</tt>: wakes up graph waiters.

    ##
    # :method: count_graph_users
    # <tt>count_graph_users()</tt>.

    # <tt>get_topic_names_and_types(no_demangle)</tt> -> Hash.
    def topic_names_and_types(no_demangle: false)
      native_topic_names_and_types(no_demangle)
    end

    # <tt>get_publishers_info_by_topic(topic_name, no_mangle)</tt>.
    def get_publishers_info_by_topic(topic_name, no_mangle: false)
      native_get_publishers_info_by_topic(topic_name, no_mangle)
    end

    # <tt>get_subscriptions_info_by_topic(topic_name, no_mangle)</tt>.
    def get_subscriptions_info_by_topic(topic_name, no_mangle: false)
      native_get_subscriptions_info_by_topic(topic_name, no_mangle)
    end
  end

  # <tt>rclcpp::node_interfaces::NodeLoggingInterface</tt>.
  class NodeLoggingInterface
    ##
    # :method: logger
    # <tt>get_logger()</tt> -> RbROS2::Logger.

    ##
    # :method: logger_name
    # <tt>get_logger_name()</tt>.

    ##
    # :method: create_logger_services(node_services)
    # <tt>create_logger_services(node_services)</tt>: creates the
    # <tt>~/get_logger_levels</tt> and <tt>~/set_logger_levels</tt> services
    # (+node_services+ is an RbROS2::NodeServicesInterface).
  end

  # <tt>rclcpp::node_interfaces::NodeTimersInterface</tt>.
  class NodeTimersInterface
    # <tt>add_timer(timer, callback_group)</tt>.
    def add_timer(timer, callback_group = nil)
      native_add_timer(timer, callback_group)
    end
  end

  # <tt>rclcpp::node_interfaces::NodeTopicsInterface</tt>. The factory based
  # +create_publisher+ / +create_subscription+ are C++ only: use
  # Node#create_publisher / Node#create_subscription.
  class NodeTopicsInterface
    ##
    # :method: node_base_interface
    # <tt>get_node_base_interface()</tt> -> RbROS2::NodeBaseInterface.

    ##
    # :method: node_timers_interface
    # <tt>get_node_timers_interface()</tt> -> RbROS2::NodeTimersInterface.

    # <tt>add_publisher(publisher, callback_group)</tt>.
    def add_publisher(publisher, callback_group = nil)
      native_add_publisher(publisher, callback_group)
    end

    # <tt>add_subscription(subscription, callback_group)</tt>.
    def add_subscription(subscription, callback_group = nil)
      native_add_subscription(subscription, callback_group)
    end

    # <tt>resolve_topic_name(name, only_expand)</tt>.
    def resolve_topic_name(name, only_expand: false)
      native_resolve_topic_name(name, only_expand)
    end
  end

  # <tt>rclcpp::node_interfaces::NodeServicesInterface</tt>.
  class NodeServicesInterface
    # <tt>add_client(client, group)</tt>.
    def add_client(client, group = nil)
      native_add_client(client, group)
    end

    # <tt>add_service(service, group)</tt>.
    def add_service(service, group = nil)
      native_add_service(service, group)
    end

    # <tt>resolve_service_name(name, only_expand)</tt>.
    def resolve_service_name(name, only_expand: false)
      native_resolve_service_name(name, only_expand)
    end
  end

  # <tt>rclcpp::node_interfaces::NodeParametersInterface</tt>. Same
  # conversions as the parameter methods of RbROS2::Node.
  class NodeParametersInterface
    ##
    # :method: undeclare_parameter(name)
    # <tt>undeclare_parameter(name)</tt>.

    ##
    # :method: parameter?(name)
    # <tt>has_parameter(name)</tt>.

    ##
    # :method: get_parameter(name)
    # <tt>get_parameter(name)</tt> -> RbROS2::Parameter.

    ##
    # :method: get_parameters_by_prefix(prefix)
    # <tt>get_parameters_by_prefix(prefix, parameters)</tt> -> Hash of
    # RbROS2::Parameter by name, or +nil+ when none matched.

    ##
    # :method: get_parameter_types(names)
    # <tt>get_parameter_types(names)</tt> -> Array<Symbol>.

    ##
    # :method: remove_pre_set_parameters_callback(handle)
    # <tt>remove_pre_set_parameters_callback(handler)</tt>.

    ##
    # :method: remove_on_set_parameters_callback(handle)
    # <tt>remove_on_set_parameters_callback(handler)</tt>.

    ##
    # :method: remove_post_set_parameters_callback(handle)
    # <tt>remove_post_set_parameters_callback(handler)</tt>.

    ##
    # :method: parameter_overrides
    # <tt>get_parameter_overrides()</tt> -> Hash of values by name.

    # <tt>declare_parameter(name, default_value or type, descriptor, ignore_override)</tt>.
    def declare_parameter(name, default_value = nil, descriptor: nil, ignore_override: false)
      native_declare_parameter(name, default_value, descriptor&.to_h, ignore_override)
    end

    # <tt>set_parameters(parameters)</tt> -> Array of +SetParametersResult+.
    def set_parameters(parameters)
      RclInterfaces.messages('SetParametersResult', native_set_parameters(parameters))
    end

    # <tt>set_parameters_atomically(parameters)</tt> -> +SetParametersResult+.
    def set_parameters_atomically(parameters)
      RclInterfaces.message('SetParametersResult', native_set_parameters_atomically(parameters))
    end

    # <tt>get_parameters(names)</tt> -> Array<RbROS2::Parameter>.
    def get_parameters(names)
      native_get_parameters(names)
    end

    # <tt>describe_parameters(names)</tt> -> Array of +ParameterDescriptor+.
    def describe_parameters(names)
      RclInterfaces.messages('ParameterDescriptor', native_describe_parameters(names))
    end

    # <tt>list_parameters(prefixes, depth)</tt> -> +ListParametersResult+.
    def list_parameters(prefixes, depth)
      RclInterfaces.message('ListParametersResult', native_list_parameters(prefixes, depth))
    end

    # <tt>add_pre_set_parameters_callback(callback)</tt>; the block may modify the array.
    def add_pre_set_parameters_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_pre_set_parameters_callback(lambda { |parameters|
        callback.call(parameters)
        parameters
      })
    end

    # <tt>add_on_set_parameters_callback(callback)</tt>; the block returns a +SetParametersResult+.
    def add_on_set_parameters_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_on_set_parameters_callback(->(parameters) { callback.call(parameters).to_h })
    end

    # <tt>add_post_set_parameters_callback(callback)</tt>.
    def add_post_set_parameters_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_post_set_parameters_callback(callback)
    end
  end

  # <tt>rclcpp::node_interfaces::NodeTimeSourceInterface</tt> (no methods).
  class NodeTimeSourceInterface
    # No methods: the interface only marks nodes with a time source.
  end

  # <tt>rclcpp::node_interfaces::NodeWaitablesInterface</tt>.
  class NodeWaitablesInterface
    # <tt>add_waitable(waitable, group)</tt> (RbROS2::Waitable).
    def add_waitable(waitable, group = nil)
      native_add_waitable(waitable, group)
    end

    # <tt>remove_waitable(waitable, group)</tt>.
    def remove_waitable(waitable, group = nil)
      native_remove_waitable(waitable, group)
    end
  end
end
