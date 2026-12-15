# frozen_string_literal: true

module RbROS2
  # Initialization options (<tt>rclcpp::InitOptions</tt>).
  #
  # Native methods: +auto_initialize_logging?+, +auto_initialize_logging=+,
  # +shutdown_on_signal?+, +shutdown_on_signal=+, +domain_id+, +domain_id=+,
  # +use_default_domain_id+.
  class InitOptions
    ##
    # :method: auto_initialize_logging?
    # <tt>InitOptions::auto_initialize_logging()</tt>.

    ##
    # :method: auto_initialize_logging=
    # <tt>InitOptions::auto_initialize_logging(bool)</tt>.

    ##
    # :method: shutdown_on_signal?
    # <tt>InitOptions::shutdown_on_signal</tt> field.

    ##
    # :method: shutdown_on_signal=
    # Sets <tt>InitOptions::shutdown_on_signal</tt>.

    ##
    # :method: domain_id
    # <tt>InitOptions::get_domain_id()</tt>.

    ##
    # :method: domain_id=
    # <tt>InitOptions::set_domain_id(id)</tt>.

    ##
    # :method: use_default_domain_id
    # <tt>InitOptions::use_default_domain_id()</tt>.
  end

  # Context of a ROS 2 session (<tt>rclcpp::Context</tt>).
  #
  # Native methods: +valid?+, +init_options+, +domain_id+, +shutdown_reason+,
  # <tt>shutdown(reason)</tt>, <tt>sleep_for(duration)</tt>,
  # +interrupt_all_sleep_for+, <tt>remove_pre_shutdown_callback(handle)</tt>,
  # +pre_shutdown_callbacks+ and <tt>Context.global_default</tt>
  # (<tt>rclcpp::contexts::get_global_default_context</tt>).
  class Context
    ##
    # :method: pre_shutdown_callbacks
    # Array of RbROS2::PreShutdownCallbackHandle (<tt>Context::get_pre_shutdown_callbacks()</tt>).

    ##
    # :method: init_options
    # RbROS2::InitOptions used to initialize the context (<tt>Context::get_init_options()</tt>).

    ##
    # :method: shutdown_reason
    # Reason given to #shutdown, or empty String (<tt>Context::shutdown_reason()</tt>).

    ##
    # :method: interrupt_all_sleep_for
    # Wakes all threads blocked in #sleep_for (<tt>Context::interrupt_all_sleep_for()</tt>).

    ##
    # :method: remove_pre_shutdown_callback(handle)
    # Unregisters a callback added by #add_pre_shutdown_callback (<tt>Context::remove_pre_shutdown_callback</tt>).

    ##
    # :singleton-method: global_default
    # The global default context (<tt>rclcpp::contexts::get_global_default_context()</tt>).

    # Initializes the context (<tt>rclcpp::Context::init</tt>).
    def init(argv = [], init_options = nil)
      native_init(argv, init_options)
    end

    # Calls the block on shutdown; returns the block (<tt>Context::on_shutdown</tt>).
    def on_shutdown(&callback)
      raise ArgumentError, 'block required' unless callback

      native_on_shutdown(callback)
    end

    # Calls the block on shutdown; returns an RbROS2::OnShutdownCallbackHandle
    # (<tt>Context::add_on_shutdown_callback</tt>).
    def add_on_shutdown_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_on_shutdown_callback(callback)
    end

    # Calls the block before shutdown; returns an RbROS2::PreShutdownCallbackHandle
    # (<tt>Context::add_pre_shutdown_callback</tt>).
    def add_pre_shutdown_callback(&callback)
      raise ArgumentError, 'block required' unless callback

      native_add_pre_shutdown_callback(callback)
    end

    ##
    # :method: remove_on_shutdown_callback
    # :call-seq: remove_on_shutdown_callback(handle) -> true or false
    #
    # <tt>Context::remove_on_shutdown_callback</tt>.

    ##
    # :method: on_shutdown_callbacks
    # :call-seq: on_shutdown_callbacks -> Array<Proc>
    #
    # Registered Ruby shutdown callbacks (<tt>Context::get_on_shutdown_callbacks</tt>;
    # callbacks registered internally by rclcpp are omitted).
  end

  # Handle of a shutdown callback (<tt>rclcpp::ShutdownCallbackHandle</tt>);
  # also named OnShutdownCallbackHandle and PreShutdownCallbackHandle.
  class ShutdownCallbackHandle
    # Returned by Context#add_on_shutdown_callback and Context#add_pre_shutdown_callback.
  end
end
