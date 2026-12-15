# frozen_string_literal: true

module RbROS2
  # Named logger (<tt>rclcpp::Logger</tt>); obtain via RbROS2.get_logger or
  # Node#logger.
  #
  # Native methods: +name+, <tt>get_child(suffix)</tt>, <tt>level=</tt>,
  # +effective_level+ (levels: +:unset+, +:debug+, +:info+, +:warn+, +:error+,
  # +:fatal+) and <tt>debug/info/warn/error/fatal(message)</tt> mapping
  # to <tt>RCLCPP_DEBUG</tt> ... <tt>RCLCPP_FATAL</tt>, plus the
  # <tt>_once</tt>, <tt>_expression</tt>, <tt>_function</tt>, <tt>_skipfirst</tt>,
  # <tt>_throttle</tt> and <tt>_skipfirst_throttle</tt> variants of each
  # level. Variants keeping state (once, skip first, throttle) keep it per
  # call site (file and line of the caller), like the static variables of
  # the C++ macros. <tt>RCLCPP_*_STREAM*</tt> macros have no Ruby
  # counterpart: use string interpolation.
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

    ##
    # :method: debug_once(message)
    # <tt>RCLCPP_DEBUG_ONCE(logger, message)</tt>: logs only the first time this call site runs.

    ##
    # :method: debug_expression(expression, message)
    # <tt>RCLCPP_DEBUG_EXPRESSION(logger, expression, message)</tt>: logs when +expression+ is truthy.

    ##
    # :method: debug_function(callable, message)
    # <tt>RCLCPP_DEBUG_FUNCTION(logger, function, message)</tt>: logs when <tt>callable.call</tt> is truthy.

    ##
    # :method: debug_skipfirst(message)
    # <tt>RCLCPP_DEBUG_SKIPFIRST(logger, message)</tt>: skips the first call at this call site.

    ##
    # :method: debug_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_DEBUG_THROTTLE(logger, clock, duration, message)</tt>: logs at most once per
    # +duration_ms+ milliseconds of +clock+ (RbROS2::Clock) at this call site.

    ##
    # :method: debug_skipfirst_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_DEBUG_SKIPFIRST_THROTTLE(logger, clock, duration, message)</tt>: as
    # <tt>debug_throttle</tt>, skipping the first message that passes the throttle.
    ##
    # :method: info_once(message)
    # <tt>RCLCPP_INFO_ONCE(logger, message)</tt>: logs only the first time this call site runs.

    ##
    # :method: info_expression(expression, message)
    # <tt>RCLCPP_INFO_EXPRESSION(logger, expression, message)</tt>: logs when +expression+ is truthy.

    ##
    # :method: info_function(callable, message)
    # <tt>RCLCPP_INFO_FUNCTION(logger, function, message)</tt>: logs when <tt>callable.call</tt> is truthy.

    ##
    # :method: info_skipfirst(message)
    # <tt>RCLCPP_INFO_SKIPFIRST(logger, message)</tt>: skips the first call at this call site.

    ##
    # :method: info_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_INFO_THROTTLE(logger, clock, duration, message)</tt>: logs at most once per
    # +duration_ms+ milliseconds of +clock+ (RbROS2::Clock) at this call site.

    ##
    # :method: info_skipfirst_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_INFO_SKIPFIRST_THROTTLE(logger, clock, duration, message)</tt>: as
    # <tt>info_throttle</tt>, skipping the first message that passes the throttle.
    ##
    # :method: warn_once(message)
    # <tt>RCLCPP_WARN_ONCE(logger, message)</tt>: logs only the first time this call site runs.

    ##
    # :method: warn_expression(expression, message)
    # <tt>RCLCPP_WARN_EXPRESSION(logger, expression, message)</tt>: logs when +expression+ is truthy.

    ##
    # :method: warn_function(callable, message)
    # <tt>RCLCPP_WARN_FUNCTION(logger, function, message)</tt>: logs when <tt>callable.call</tt> is truthy.

    ##
    # :method: warn_skipfirst(message)
    # <tt>RCLCPP_WARN_SKIPFIRST(logger, message)</tt>: skips the first call at this call site.

    ##
    # :method: warn_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_WARN_THROTTLE(logger, clock, duration, message)</tt>: logs at most once per
    # +duration_ms+ milliseconds of +clock+ (RbROS2::Clock) at this call site.

    ##
    # :method: warn_skipfirst_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_WARN_SKIPFIRST_THROTTLE(logger, clock, duration, message)</tt>: as
    # <tt>warn_throttle</tt>, skipping the first message that passes the throttle.
    ##
    # :method: error_once(message)
    # <tt>RCLCPP_ERROR_ONCE(logger, message)</tt>: logs only the first time this call site runs.

    ##
    # :method: error_expression(expression, message)
    # <tt>RCLCPP_ERROR_EXPRESSION(logger, expression, message)</tt>: logs when +expression+ is truthy.

    ##
    # :method: error_function(callable, message)
    # <tt>RCLCPP_ERROR_FUNCTION(logger, function, message)</tt>: logs when <tt>callable.call</tt> is truthy.

    ##
    # :method: error_skipfirst(message)
    # <tt>RCLCPP_ERROR_SKIPFIRST(logger, message)</tt>: skips the first call at this call site.

    ##
    # :method: error_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_ERROR_THROTTLE(logger, clock, duration, message)</tt>: logs at most once per
    # +duration_ms+ milliseconds of +clock+ (RbROS2::Clock) at this call site.

    ##
    # :method: error_skipfirst_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_ERROR_SKIPFIRST_THROTTLE(logger, clock, duration, message)</tt>: as
    # <tt>error_throttle</tt>, skipping the first message that passes the throttle.
    ##
    # :method: fatal_once(message)
    # <tt>RCLCPP_FATAL_ONCE(logger, message)</tt>: logs only the first time this call site runs.

    ##
    # :method: fatal_expression(expression, message)
    # <tt>RCLCPP_FATAL_EXPRESSION(logger, expression, message)</tt>: logs when +expression+ is truthy.

    ##
    # :method: fatal_function(callable, message)
    # <tt>RCLCPP_FATAL_FUNCTION(logger, function, message)</tt>: logs when <tt>callable.call</tt> is truthy.

    ##
    # :method: fatal_skipfirst(message)
    # <tt>RCLCPP_FATAL_SKIPFIRST(logger, message)</tt>: skips the first call at this call site.

    ##
    # :method: fatal_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_FATAL_THROTTLE(logger, clock, duration, message)</tt>: logs at most once per
    # +duration_ms+ milliseconds of +clock+ (RbROS2::Clock) at this call site.

    ##
    # :method: fatal_skipfirst_throttle(clock, duration_ms, message)
    # <tt>RCLCPP_FATAL_SKIPFIRST_THROTTLE(logger, clock, duration, message)</tt>: as
    # <tt>fatal_throttle</tt>, skipping the first message that passes the throttle.

    # Severities of the logging methods, lowest first.
    LEVELS = %i[debug info warn error fatal].freeze

    LEVELS.each do |level|
      define_method(:"#{level}_once") do |message|
        log_conditional(level, :once, nil, nil, message)
      end

      define_method(:"#{level}_expression") do |expression, message|
        log_conditional(level, :expression, expression, nil, message)
      end

      define_method(:"#{level}_function") do |callable, message|
        log_conditional(level, :function, callable, nil, message)
      end

      define_method(:"#{level}_skipfirst") do |message|
        log_conditional(level, :skipfirst, nil, nil, message)
      end

      define_method(:"#{level}_throttle") do |clock, duration_ms, message|
        log_conditional(level, :throttle, clock, duration_ms, message)
      end

      define_method(:"#{level}_skipfirst_throttle") do |clock, duration_ms, message|
        log_conditional(level, :skipfirst_throttle, clock, duration_ms, message)
      end
    end

    private

    # Call site state is kept per caller location and variant, as the C++
    # macros keep it per expansion.
    def log_conditional(level, kind, arg, duration_ms, message)
      location = caller_locations(2, 1).first
      site = "#{location.path}:#{location.lineno}:#{level}_#{kind}"
      native_log_conditional(level, kind, site, arg, duration_ms, message)
      nil
    end
  end
end
