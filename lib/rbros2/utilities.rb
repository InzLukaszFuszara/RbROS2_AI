# frozen_string_literal: true

# Bindings for <tt>rclcpp/utilities.hpp</tt>.
module RbROS2
  # Default reason passed to <tt>rclcpp::shutdown</tt>.
  DEFAULT_SHUTDOWN_REASON = 'user called rclcpp::shutdown()'

  class << self
    # Initializes the global context (<tt>rclcpp::init</tt>).
    #
    # +argv+ - command line including the program name, e.g.
    # <tt>[$PROGRAM_NAME, *ARGV]</tt>.
    # +init_options+ - RbROS2::InitOptions or +nil+ for defaults.
    # +signal_handler_options+ - +:all+, +:sigint+, +:sigterm+ or +:none+.
    def init(argv = [], init_options: nil, signal_handler_options: :all)
      native_init(argv, init_options, signal_handler_options)
    end

    # Initializes and returns +argv+ without ROS arguments
    # (<tt>rclcpp::init_and_remove_ros_arguments</tt>).
    def init_and_remove_ros_arguments(argv, init_options: nil)
      native_init_and_remove_ros_arguments(argv, init_options)
    end

    # Shuts down +context+ (global default when +nil+); <tt>rclcpp::shutdown</tt>.
    def shutdown(context = nil, reason = DEFAULT_SHUTDOWN_REASON)
      native_shutdown(context, reason)
    end

    # Returns +true+ while +context+ is valid (<tt>rclcpp::ok</tt>).
    def ok?(context = nil)
      native_ok(context)
    end

    # Sleeps for +duration+ (RbROS2::Duration) unless +context+ shuts down
    # (<tt>rclcpp::sleep_for</tt>). Returns +true+ if the full time elapsed.
    def sleep_for(duration, context = nil)
      native_sleep_for(duration, context)
    end

    # Installs rclcpp signal handlers (<tt>rclcpp::install_signal_handlers</tt>).
    def install_signal_handlers(options = :all)
      native_install_signal_handlers(options)
    end

    # Expands a topic or service name (<tt>rclcpp::expand_topic_or_service_name</tt>).
    def expand_topic_or_service_name(name, node_name, namespace, service: false)
      native_expand_topic_or_service_name(name, node_name, namespace, service)
    end

    # Checks whether publisher and subscription QoS are compatible
    # (<tt>rclcpp::qos_check_compatible</tt>).
    def qos_check_compatible(publisher_qos, subscription_qos)
      QoSCheckCompatibleResult.new(*native_qos_check_compatible(publisher_qos, subscription_qos))
    end

    # Creates a timer on +clock+ calling the block every +period+
    # (RbROS2::Duration) while +node+ spins (<tt>rclcpp::create_timer</tt>).
    def create_timer(node, clock, period, autostart: true, group: nil, &callback)
      raise ArgumentError, 'block required' unless callback

      native_create_timer(node, clock, period, autostart, group, callback)
    end

    # Calls the block when +context+ (global default when +nil+) shuts down;
    # returns the block (<tt>rclcpp::on_shutdown</tt>). Callbacks requested
    # by rclcpp threads (e.g. the signal handler on Ctrl-C) run on a Ruby
    # worker thread; the process waits for them before it exits.
    def on_shutdown(context = nil, &callback)
      raise ArgumentError, 'block required' unless callback

      native_on_shutdown(context, callback)
    end

    private :native_expand_topic_or_service_name, :native_qos_check_compatible, :native_create_timer,
            :native_init, :native_init_and_remove_ros_arguments, :native_shutdown,
            :native_ok, :native_sleep_for, :native_install_signal_handlers, :native_on_shutdown
  end
end
