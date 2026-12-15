# frozen_string_literal: true

module RbROS2
  # Named logger (<tt>rclcpp::Logger</tt>); obtain via RbROS2.get_logger or
  # Node#logger.
  #
  # Native methods: +name+, <tt>get_child(suffix)</tt>, <tt>level=</tt>,
  # +effective_level+ (levels: +:unset+, +:debug+, +:info+, +:warn+, +:error+,
  # +:fatal+) and <tt>debug/info/warn/error/fatal(message)</tt> mapping
  # to <tt>RCLCPP_DEBUG</tt> ... <tt>RCLCPP_FATAL</tt>.
  class Logger
    ##
    # :method: name
    # <tt>Logger::get_name()</tt>.

    ##
    # :method: get_child(suffix)
    # <tt>Logger::get_child(suffix)</tt> -> RbROS2::Logger.

    ##
    # :method: level=
    # <tt>Logger::set_level(level)</tt>.

    ##
    # :method: effective_level
    # <tt>Logger::get_effective_level()</tt> -> Symbol.

    ##
    # :method: debug(message)
    # <tt>RCLCPP_DEBUG(logger, message)</tt>.

    ##
    # :method: info(message)
    # <tt>RCLCPP_INFO(logger, message)</tt>.

    ##
    # :method: warn(message)
    # <tt>RCLCPP_WARN(logger, message)</tt>.

    ##
    # :method: error(message)
    # <tt>RCLCPP_ERROR(logger, message)</tt>.

    ##
    # :method: fatal(message)
    # <tt>RCLCPP_FATAL(logger, message)</tt>.
  end
end
