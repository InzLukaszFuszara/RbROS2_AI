# frozen_string_literal: true

module RbROS2
  # Initialization options (<tt>rclcpp::InitOptions</tt>).
  #
  # Native methods: +auto_initialize_logging?+, +auto_initialize_logging=+,
  # +shutdown_on_signal+, +shutdown_on_signal=+, +domain_id+, +domain_id=+,
  # +use_default_domain_id+.
  class InitOptions
    ##
    # :method: auto_initialize_logging?
    # <tt>InitOptions::auto_initialize_logging()</tt>.

    ##
    # :method: auto_initialize_logging=
    # <tt>InitOptions::auto_initialize_logging(bool)</tt>.

    ##
    # :method: shutdown_on_signal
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
  # +interrupt_all_sleep_for+ and <tt>Context.global_default</tt>
  # (<tt>rclcpp::contexts::get_global_default_context</tt>).
  class Context
    # Initializes the context (<tt>rclcpp::Context::init</tt>).
    def init(argv = [], init_options = nil)
      native_init(argv, init_options)
    end
  end
end
