# frozen_string_literal: true

module RbROS2
  # Time span (<tt>rclcpp::Duration</tt>).
  #
  # Native methods: +nanoseconds+, +seconds+, <tt>+</tt>, <tt>-</tt>,
  # <tt>*</tt>, <tt><=></tt> and <tt>Duration.from_seconds</tt>,
  # <tt>Duration.from_nanoseconds</tt>, <tt>Duration.max</tt>.
  class Duration
    include Comparable

    # Creates a duration of +seconds+ plus +nanoseconds+.
    def initialize(seconds, nanoseconds = 0)
      super()
      native_initialize(seconds, nanoseconds)
    end
  end

  # Point in time of a clock type (<tt>rclcpp::Time</tt>).
  #
  # Native methods: +nanoseconds+, +seconds+, +clock_type+,
  # <tt>+(duration)</tt>, <tt>-(time_or_duration)</tt>, <tt><=></tt>.
  class Time
    include Comparable

    # Clock types: +:ros_time+, +:system_time+, +:steady_time+.
    def initialize(seconds = 0, nanoseconds = 0, clock_type = :system_time)
      super()
      native_initialize(seconds, nanoseconds, clock_type)
    end

    # Maximum time value (<tt>rclcpp::Time::max</tt>).
    def self.max(clock_type = :system_time)
      native_max(clock_type)
    end
    private_class_method :native_max
  end

  # Clock (<tt>rclcpp::Clock</tt>).
  #
  # Native methods: +now+, +clock_type+, +ros_time_is_active?+, +started?+,
  # +cancel_sleep_or_wait+.
  class Clock
    # Creates a clock of +clock_type+.
    def initialize(clock_type = :system_time)
      super()
      native_initialize(clock_type)
    end

    # Sleeps until +time+ (RbROS2::Time); <tt>rclcpp::Clock::sleep_until</tt>.
    def sleep_until(time, context = nil)
      native_sleep_until(time, context)
    end

    # Sleeps for +duration+; <tt>rclcpp::Clock::sleep_for</tt>.
    def sleep_for(duration, context = nil)
      native_sleep_for(duration, context)
    end

    # Waits until the clock starts; +timeout+ RbROS2::Duration or +nil+ (forever).
    def wait_until_started(timeout = nil, context = nil)
      native_wait_until_started(timeout, context)
    end
  end
end
