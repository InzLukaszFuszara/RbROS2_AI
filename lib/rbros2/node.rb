# frozen_string_literal: true

module RbROS2
  # Options used to create a node (<tt>rclcpp::NodeOptions</tt>).
  #
  # Native accessors: +context+, +arguments+, +clock_type+ and boolean
  # <tt>option?</tt> / <tt>option=</tt> pairs for +use_global_arguments+,
  # +enable_rosout+, +use_intra_process_comms+, +enable_topic_statistics+,
  # +start_parameter_services+, +start_parameter_event_publisher+,
  # +use_clock_thread+, +enable_logger_service+, +allow_undeclared_parameters+,
  # +automatically_declare_parameters_from_overrides+.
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
  end
end
