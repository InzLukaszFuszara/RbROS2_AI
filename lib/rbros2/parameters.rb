# frozen_string_literal: true

# Bindings for rclcpp parameters.
module RbROS2
  # Builds an +rcl_interfaces+ message from a Hash (internal).
  module RclInterfaces # :nodoc:
    module_function

    def message(name, values)
      Message.load("rcl_interfaces/msg/#{name}").coerce(values)
    end

    def messages(name, list)
      list.map { |values| message(name, values) }
    end
  end

  # Parameter value (<tt>rclcpp::ParameterValue</tt>).
  #
  # Types (symbols): +:not_set+, +:bool+, +:integer+, +:double+, +:string+,
  # +:byte_array+ (binary String), +:bool_array+, +:integer_array+,
  # +:double_array+, +:string_array+.
  #
  # Native methods: +type+, +get+ (Ruby value), +to_s+
  # (<tt>rclcpp::to_string</tt>), <tt>==</tt>.
  class ParameterValue
    # Creates a value; the type is inferred from +value+ unless +type+ is given
    # (needed for empty arrays).
    def initialize(value = nil, type = nil)
      super()
      native_initialize(value, type)
    end

    # Creates a value from an <tt>rcl_interfaces/msg/ParameterValue</tt> message.
    def self.from_value_msg(msg)
      native_from_value_msg(msg.to_h)
    end
    private_class_method :native_from_value_msg

    # <tt>rcl_interfaces/msg/ParameterValue</tt> message.
    def to_value_msg
      RclInterfaces.message('ParameterValue', native_to_value_msg)
    end
  end

  # Named parameter (<tt>rclcpp::Parameter</tt>).
  #
  # Native methods: +name+, +type+, +type_name+, +parameter_value+,
  # +value+ (Ruby value), +value_to_string+, +to_s+ (<tt>operator<<</tt>),
  # <tt>==</tt> and typed getters +as_bool+, +as_int+, +as_double+,
  # +as_string+, +as_byte_array+, +as_bool_array+, +as_integer_array+,
  # +as_double_array+, +as_string_array+.
  class Parameter
    ##
    # :method: value
    # Ruby value (<tt>Parameter::get_value()</tt>).

    ##
    # :method: parameter_value
    # RbROS2::ParameterValue (<tt>Parameter::get_parameter_value()</tt>).

    ##
    # :method: value_to_string
    # <tt>Parameter::value_to_string()</tt>.

    ##
    # :method: as_bool
    # <tt>Parameter::as_bool()</tt>; raises RbROS2::ParameterTypeException on a type mismatch.

    ##
    # :method: as_int
    # <tt>Parameter::as_int()</tt>.

    ##
    # :method: as_double
    # <tt>Parameter::as_double()</tt>.

    ##
    # :method: as_string
    # <tt>Parameter::as_string()</tt>.

    ##
    # :method: as_byte_array
    # <tt>Parameter::as_byte_array()</tt> (binary String).

    ##
    # :method: as_bool_array
    # <tt>Parameter::as_bool_array()</tt>.

    ##
    # :method: as_integer_array
    # <tt>Parameter::as_integer_array()</tt>.

    ##
    # :method: as_double_array
    # <tt>Parameter::as_double_array()</tt>.

    ##
    # :method: as_string_array
    # <tt>Parameter::as_string_array()</tt>.

    # +value+ - Ruby value or RbROS2::ParameterValue.
    def initialize(name, value = nil)
      super()
      native_initialize(name, value)
    end

    # Creates a parameter from an <tt>rcl_interfaces/msg/Parameter</tt> message.
    def self.from_parameter_msg(msg)
      native_from_parameter_msg(msg.to_h)
    end
    private_class_method :native_from_parameter_msg

    # <tt>rcl_interfaces/msg/Parameter</tt> message.
    def to_parameter_msg
      RclInterfaces.message('Parameter', native_to_parameter_msg)
    end

    # <tt>rcl_interfaces/msg/ParameterValue</tt> message (<tt>get_value_message</tt>).
    def value_message
      RclInterfaces.message('ParameterValue', native_value_message)
    end
  end

  # Handles returned by Node#add_*_parameters_callback; keep them to keep the
  # callback registered (<tt>rclcpp::node_interfaces::*SetParametersCallbackHandle</tt>).
  class PreSetParametersCallbackHandle
    # Opaque handle.
  end

  # Handle of Node#add_on_set_parameters_callback.
  class OnSetParametersCallbackHandle
    # Opaque handle.
  end

  # Handle of Node#add_post_set_parameters_callback.
  class PostSetParametersCallbackHandle
    # Opaque handle.
  end

  # Asynchronous client of a node's parameter services
  # (<tt>rclcpp::AsyncParametersClient</tt>). Methods return RbROS2::Future;
  # with a block, the block is called with the future when it completes.
  class AsyncParametersClient
    ##
    # :method: service_is_ready?
    # <tt>AsyncParametersClient::service_is_ready()</tt>.

    # +remote_node_name+ - node whose parameters are used ('' = +node+).
    def initialize(node, remote_node_name = '', qos: ParametersQoS.new, group: nil)
      super()
      native_initialize(node, remote_node_name, qos, group)
    end

    # Future of Array<RbROS2::Parameter>.
    def get_parameters(names, &callback)
      call(:native_get_parameters, names, callback)
    end

    # Future of Array<ParameterDescriptor>.
    def describe_parameters(names, &callback)
      call(:native_describe_parameters, names, callback) { |list| RclInterfaces.messages('ParameterDescriptor', list) }
    end

    # Future of Array of type symbols.
    def get_parameter_types(names, &callback)
      call(:native_get_parameter_types, names, callback)
    end

    # Future of Array<SetParametersResult>.
    def set_parameters(parameters, &callback)
      call(:native_set_parameters, parameters, callback) { |list| RclInterfaces.messages('SetParametersResult', list) }
    end

    # Future of SetParametersResult.
    def set_parameters_atomically(parameters, &callback)
      call(:native_set_parameters_atomically, parameters, callback) do |result|
        RclInterfaces.message('SetParametersResult', result)
      end
    end

    # Future of Array<SetParametersResult>.
    def delete_parameters(names)
      results_future(native_delete_parameters(names))
    end

    # Loads parameters from a YAML file path or a parameter map
    # (Hash node name => Array<Parameter>). Future of Array<SetParametersResult>.
    def load_parameters(source)
      results_future(native_load_parameters(source))
    end

    # Future of ListParametersResult.
    def list_parameters(prefixes, depth, &callback)
      future = native_list_parameters(prefixes, depth, attach(callback) { |r| list_result(r) })
      future.attach { |result| list_result(result) }
    end

    # Waits for the parameter services; +timeout+ RbROS2::Duration or +nil+.
    def wait_for_service(timeout = nil)
      native_wait_for_service(timeout)
    end

    # Subscribes to parameter events of this client's node
    # (<tt>AsyncParametersClient::on_parameter_event</tt>).
    def on_parameter_event(qos: ParameterEventsQoS.new, &callback)
      raise ArgumentError, 'block required' unless callback

      AsyncParametersClient.event_subscription(native_on_parameter_event(qos,
                                                                         AsyncParametersClient.event_proc(callback)))
    end

    # Subscribes +node+ to parameter events (static
    # <tt>AsyncParametersClient::on_parameter_event</tt>).
    def self.on_parameter_event(node, qos: ParameterEventsQoS.new, &callback)
      raise ArgumentError, 'block required' unless callback

      event_subscription(native_on_parameter_event(node, qos, event_proc(callback)))
    end

    # Proc converting event Hashes to ParameterEvent messages (internal).
    def self.event_proc(callback) # :nodoc:
      ->(event) { callback.call(RclInterfaces.message('ParameterEvent', event)) }
    end

    # Sets the message type of a parameter event subscription (internal).
    def self.event_subscription(subscription) # :nodoc:
      subscription.instance_variable_set(:@message_type, Message.load('rcl_interfaces/msg/ParameterEvent'))
      subscription
    end

    private_class_method :native_on_parameter_event

    private

    def call(method, argument, callback, &convert)
      convert ||= :itself.to_proc
      send(method, argument, attach(callback, &convert)).attach(&convert)
    end

    def attach(callback, &convert)
      callback && ->(future) { callback.call(future.attach(&convert)) }
    end

    def results_future(future)
      future.attach { |list| RclInterfaces.messages('SetParametersResult', list) }
    end

    def list_result(result)
      RclInterfaces.message('ListParametersResult', result)
    end
  end

  # Blocking client of a node's parameter services
  # (<tt>rclcpp::SyncParametersClient</tt>). It spins +node+ internally;
  # +timeout+ (RbROS2::Duration) +nil+ waits forever.
  #
  # Native methods: <tt>parameter?(name)</tt>,
  # <tt>get_parameter(name[, default])</tt>, +service_is_ready?+.
  class SyncParametersClient
    ##
    # :method: service_is_ready?
    # <tt>SyncParametersClient::service_is_ready()</tt>.

    # +remote_node_name+ - node whose parameters are used ('' = +node+).
    # +executor+ - RbROS2::Executor used to wait for responses (a private
    # SingleThreadedExecutor when +nil+).
    def initialize(node, remote_node_name = '', qos: ParametersQoS.new, executor: nil)
      super()
      native_initialize(executor, node, remote_node_name, qos)
    end

    # Array<RbROS2::Parameter>.
    def get_parameters(names, timeout = nil)
      native_get_parameters(names, timeout)
    end

    # Array<ParameterDescriptor>.
    def describe_parameters(names, timeout = nil)
      RclInterfaces.messages('ParameterDescriptor', native_describe_parameters(names, timeout))
    end

    # Array of type symbols.
    def get_parameter_types(names, timeout = nil)
      native_get_parameter_types(names, timeout)
    end

    # Array<SetParametersResult>.
    def set_parameters(parameters, timeout = nil)
      RclInterfaces.messages('SetParametersResult', native_set_parameters(parameters, timeout))
    end

    # SetParametersResult.
    def set_parameters_atomically(parameters, timeout = nil)
      RclInterfaces.message('SetParametersResult', native_set_parameters_atomically(parameters, timeout))
    end

    # Array<SetParametersResult>.
    def delete_parameters(names, timeout = nil)
      RclInterfaces.messages('SetParametersResult', native_delete_parameters(names, timeout))
    end

    # Loads a YAML parameter file; Array<SetParametersResult>.
    def load_parameters(yaml_filename, timeout = nil)
      RclInterfaces.messages('SetParametersResult', native_load_parameters(yaml_filename, timeout))
    end

    # ListParametersResult.
    def list_parameters(prefixes, depth, timeout = nil)
      RclInterfaces.message('ListParametersResult', native_list_parameters(prefixes, depth, timeout))
    end

    # Waits for the parameter services.
    def wait_for_service(timeout = nil)
      native_wait_for_service(timeout)
    end

    # Subscribes to parameter events of the remote node.
    def on_parameter_event(&callback)
      raise ArgumentError, 'block required' unless callback

      AsyncParametersClient.event_subscription(native_on_parameter_event(AsyncParametersClient.event_proc(callback)))
    end
  end

  # Monitors parameter changes (<tt>rclcpp::ParameterEventHandler</tt>).
  # Keep the returned handles: dropping one unregisters its callback.
  #
  # Native methods: <tt>remove_parameter_callback(handle)</tt>,
  # <tt>remove_parameter_event_callback(handle)</tt>.
  class ParameterEventHandler
    ##
    # :method: remove_parameter_callback(handle)
    # <tt>ParameterEventHandler::remove_parameter_callback(handle)</tt>.

    ##
    # :method: remove_parameter_event_callback(handle)
    # <tt>ParameterEventHandler::remove_parameter_event_callback(handle)</tt>.

    # Creates a handler subscribed to parameter events of +node+'s graph.
    def initialize(node, qos: ParameterEventsQoS.new)
      super()
      native_initialize(node, qos)
    end

    # Calls the block with the RbROS2::Parameter when +parameter_name+ of
    # +node_name+ ('' = this node) changes. Returns ParameterCallbackHandle.
    def add_parameter_callback(parameter_name, node_name = '', &callback)
      raise ArgumentError, 'block required' unless callback

      native_add_parameter_callback(parameter_name, node_name, callback)
    end

    # Calls the block with every ParameterEvent message.
    # Returns ParameterEventCallbackHandle.
    def add_parameter_event_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_parameter_event_callback(AsyncParametersClient.event_proc(callback))
    end

    # RbROS2::Parameter named +parameter_name+ in +event+; raises if absent.
    def self.get_parameter_from_event(event, parameter_name, node_name = '')
      native_get_parameter_from_event(event.to_h, parameter_name, node_name)
    end

    # All parameters in +event+ (Array<RbROS2::Parameter>).
    def self.get_parameters_from_event(event)
      native_get_parameters_from_event(event.to_h)
    end
    private_class_method :native_get_parameter_from_event, :native_get_parameters_from_event
  end

  # Handle of ParameterEventHandler#add_parameter_callback
  # (<tt>rclcpp::ParameterCallbackHandle</tt>); +parameter_name+, +node_name+.
  class ParameterCallbackHandle
    ##
    # :method: parameter_name
    # Name of the observed parameter (<tt>ParameterCallbackHandle::parameter_name</tt>).

    # Native readers: +parameter_name+, +node_name+.
  end

  # Handle of ParameterEventHandler#add_parameter_event_callback.
  class ParameterEventCallbackHandle
    # Opaque handle.
  end

  # Selects events of given parameters and types from a ParameterEvent
  # (<tt>rclcpp::ParameterEventsFilter</tt>).
  class ParameterEventsFilter
    # +types+ - Array of +:new+, +:deleted+, +:changed+.
    def initialize(event, names, types)
      super()
      native_initialize(event.to_h, names, types)
    end

    # Array of <tt>[type, rcl_interfaces/msg/Parameter]</tt> (<tt>get_events</tt>).
    def events
      native_events.map { |type, parameter| [type, RclInterfaces.message('Parameter', parameter)] }
    end
  end

  # Parameter services of a node (<tt>rclcpp::ParameterService</tt>); for
  # nodes created with <tt>start_parameter_services = false</tt>.
  class ParameterService
    # Creates the services for +node+.
    def initialize(node, qos: ParametersQoS.new)
      super()
      native_initialize(node, qos)
    end
  end

  class << self
    # Reads a YAML parameter file into Hash node name => Array<Parameter>
    # (<tt>rclcpp::parameter_map_from_yaml_file</tt>).
    def parameter_map_from_yaml_file(yaml_filename, node_fqn = nil)
      native_parameter_map_from_yaml_file(yaml_filename, node_fqn)
    end

    # Parameters of +node_fqn+ (all nodes when +nil+) in a parameter map
    # (<tt>rclcpp::parameters_from_map</tt>).
    def parameters_from_map(parameter_map, node_fqn = nil)
      native_parameters_from_map(parameter_map, node_fqn)
    end
    private :native_parameter_map_from_yaml_file, :native_parameters_from_map
  end
end
