# frozen_string_literal: true

module RbROS2
  # Parameter API of RbROS2::Node (<tt>rclcpp::Node</tt> parameter methods).
  #
  # Native methods: <tt>undeclare_parameter(name)</tt>,
  # <tt>parameter?(name)</tt>, <tt>get_parameter(name)</tt> (Parameter),
  # <tt>get_parameter_or(name, alternative)</tt> (value),
  # <tt>get_parameter_types(names)</tt> and
  # <tt>remove_{pre,on,post}_set_parameters_callback(handle)</tt>.
  module NodeMethods
    ##
    # :method: undeclare_parameter(name)
    # <tt>Node::undeclare_parameter(name)</tt>.

    ##
    # :method: parameter?(name)
    # <tt>Node::has_parameter(name)</tt>.

    ##
    # :method: get_parameter(name)
    # RbROS2::Parameter (<tt>Node::get_parameter(name)</tt>).

    ##
    # :method: get_parameter_or(name, alternative)
    # Value of +name+, or +alternative+ when not set (<tt>Node::get_parameter_or</tt>).

    ##
    # :method: remove_pre_set_parameters_callback(handle)
    # <tt>Node::remove_pre_set_parameters_callback(handle)</tt>.

    ##
    # :method: remove_on_set_parameters_callback(handle)
    # <tt>Node::remove_on_set_parameters_callback(handle)</tt>.

    ##
    # :method: remove_post_set_parameters_callback(handle)
    # <tt>Node::remove_post_set_parameters_callback(handle)</tt>.

    # Declares a parameter and returns its value (<tt>Node::declare_parameter</tt>).
    # +default_value+ - Ruby value, RbROS2::ParameterValue, or a type symbol
    # (e.g. +:integer+) to declare a statically typed parameter without default.
    # +descriptor+ - ParameterDescriptor message or Hash.
    def declare_parameter(name, default_value = nil, descriptor: nil, ignore_override: false)
      native_declare_parameter(name, default_value, descriptor&.to_h, ignore_override)
    end

    # Declares parameters under +namespace+ (<tt>Node::declare_parameters</tt>);
    # +parameters+ - Hash name => value or name => [value, descriptor].
    # Returns the values ordered by name.
    def declare_parameters(namespace, parameters, ignore_overrides: false)
      entries = parameters.map do |name, value|
        value, descriptor = value if value.is_a?(Array) && value.size == 2 && descriptor_like?(value.last)
        [name.to_s, value, descriptor&.to_h]
      end
      native_declare_parameters(namespace, entries, ignore_overrides)
    end

    # Sets one parameter; returns SetParametersResult.
    def set_parameter(parameter)
      RclInterfaces.message('SetParametersResult', native_set_parameter(parameter))
    end

    # Sets parameters one by one; returns Array<SetParametersResult>.
    def set_parameters(parameters)
      RclInterfaces.messages('SetParametersResult', native_set_parameters(parameters))
    end

    # Sets parameters all or nothing; returns SetParametersResult.
    def set_parameters_atomically(parameters)
      RclInterfaces.message('SetParametersResult', native_set_parameters_atomically(parameters))
    end

    # With an Array of names returns Array<Parameter>; with a prefix String
    # returns Hash name => value, or +nil+ if none (<tt>Node::get_parameters</tt>).
    def get_parameters(names_or_prefix)
      return native_get_parameters_by_prefix(names_or_prefix) if names_or_prefix.is_a?(String)

      native_get_parameters(names_or_prefix)
    end

    # ParameterDescriptor of +name+.
    def describe_parameter(name)
      RclInterfaces.message('ParameterDescriptor', native_describe_parameter(name))
    end

    # Array<ParameterDescriptor> of +names+.
    def describe_parameters(names)
      RclInterfaces.messages('ParameterDescriptor', native_describe_parameters(names))
    end

    # ListParametersResult for +prefixes+ and +depth+.
    def list_parameters(prefixes, depth)
      RclInterfaces.message('ListParametersResult', native_list_parameters(prefixes, depth))
    end

    # The block receives the Array<Parameter> to be set and may modify it.
    # Returns PreSetParametersCallbackHandle (keep it).
    def add_pre_set_parameters_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_pre_set_parameters_callback(lambda { |parameters|
        callback.call(parameters)
        parameters
      })
    end

    # The block validates Array<Parameter> and returns SetParametersResult
    # (message or Hash). Returns OnSetParametersCallbackHandle (keep it).
    def add_on_set_parameters_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_on_set_parameters_callback(->(parameters) { callback.call(parameters).to_h })
    end

    # The block receives Array<Parameter> after they are set.
    # Returns PostSetParametersCallbackHandle (keep it).
    def add_post_set_parameters_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_post_set_parameters_callback(callback)
    end

    private

    def descriptor_like?(value)
      value.is_a?(Hash) || (value.is_a?(Message) && value.class.type_name == 'rcl_interfaces/msg/ParameterDescriptor')
    end
  end
end
