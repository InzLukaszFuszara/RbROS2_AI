# frozen_string_literal: true

module RbROS2
  # Time span (<tt>rclcpp::Duration</tt>).
  #
  # Native methods: +nanoseconds+, +seconds+, <tt>+</tt>, <tt>-</tt>,
  # <tt>*</tt>, <tt><=></tt> and <tt>Duration.from_seconds</tt>,
  # <tt>Duration.from_nanoseconds</tt>, <tt>Duration.max</tt>.
  class Duration
    ##
    # :method: nanoseconds
    # <tt>Duration::nanoseconds()</tt>.

    ##
    # :method: seconds
    # <tt>Duration::seconds()</tt> (Float).

    ##
    # :method: +(other)
    # <tt>Duration::operator+</tt>.

    ##
    # :method: -(other)
    # <tt>Duration::operator-</tt>.

    ##
    # :method: *(scale)
    # <tt>Duration::operator*</tt>.

    ##
    # :method: <=>(other)
    # Comparison (<tt>Duration::operator<</tt>, <tt>operator==</tt>, ...).

    ##
    # :singleton-method: from_seconds(seconds)
    # <tt>Duration::from_seconds(seconds)</tt>.

    ##
    # :singleton-method: from_nanoseconds(nanoseconds)
    # <tt>Duration::from_nanoseconds(nanoseconds)</tt>.

    include Comparable

    # Creates a duration of +seconds+ plus +nanoseconds+.
    def initialize(seconds, nanoseconds = 0)
      super()
      native_initialize(seconds, nanoseconds)
    end

    # Converts to a <tt>builtin_interfaces/msg/Duration</tt> message.
    def to_msg
      sec, nanosec = native_to_msg
      Message.load('builtin_interfaces/msg/Duration').new(sec: sec, nanosec: nanosec)
    end

    # Creates a duration from a <tt>builtin_interfaces/msg/Duration</tt> message.
    def self.from_msg(msg)
      native_from_msg(msg.sec, msg.nanosec)
    end
    private_class_method :native_from_msg
  end

  # Point in time of a clock type (<tt>rclcpp::Time</tt>).
  #
  # Native methods: +nanoseconds+, +seconds+, +clock_type+,
  # <tt>+(duration)</tt>, <tt>-(time_or_duration)</tt>, <tt><=></tt>.
  class Time
    ##
    # :method: nanoseconds
    # <tt>Time::nanoseconds()</tt>.

    ##
    # :method: seconds
    # <tt>Time::seconds()</tt> (Float).

    ##
    # :method: +(duration)
    # <tt>Time::operator+(Duration)</tt>.

    ##
    # :method: -(other)
    # RbROS2::Duration for a Time, RbROS2::Time for a Duration (<tt>Time::operator-</tt>).

    ##
    # :method: <=>(other)
    # Comparison of times with the same clock type (<tt>Time::operator<</tt>, ...).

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

    # Converts to a <tt>builtin_interfaces/msg/Time</tt> message.
    def to_msg
      sec, nanosec = native_to_msg
      Message.load('builtin_interfaces/msg/Time').new(sec: sec, nanosec: nanosec)
    end

    # Creates a time from a <tt>builtin_interfaces/msg/Time</tt> message.
    def self.from_msg(msg, clock_type = :ros_time)
      native_from_msg(msg.sec, msg.nanosec, clock_type)
    end
    private_class_method :native_from_msg
  end

  # Clock (<tt>rclcpp::Clock</tt>).
  #
  # Native methods: +now+, +clock_type+, +ros_time_is_active?+, +started?+,
  # +cancel_sleep_or_wait+.
  class Clock
    ##
    # :method: now
    # RbROS2::Time (<tt>Clock::now()</tt>).

    ##
    # :method: ros_time_is_active?
    # <tt>Clock::ros_time_is_active()</tt>.

    ##
    # :method: started?
    # <tt>Clock::started()</tt>.

    ##
    # :method: cancel_sleep_or_wait
    # Wakes threads blocked in #sleep_until / #sleep_for (<tt>Clock::cancel_sleep_or_wait()</tt>).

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

    # Registers callbacks around time jumps exceeding +threshold+
    # (RbROS2::JumpThreshold): +pre+ takes no arguments, +post+ receives an
    # RbROS2::TimeJump. Returns an RbROS2::JumpHandler; the callbacks stay
    # registered while it is referenced (<tt>Clock::create_jump_callback</tt>).
    def create_jump_callback(threshold, pre: nil, post: nil)
      on_post = post && ->((change, delta)) { post.call(TimeJump.new(change, delta)) }
      native_create_jump_callback(threshold.on_clock_change, threshold.min_forward, threshold.min_backward,
                                  pre, on_post)
    end
  end

  # Time jump thresholds (<tt>rcl_jump_threshold_t</tt>): +on_clock_change+
  # (Boolean), +min_forward+ and +min_backward+ (RbROS2::Duration, zero disables).
  JumpThreshold = Struct.new(:on_clock_change, :min_forward, :min_backward) do
    # Defaults: no clock change, forward and backward jumps disabled.
    def initialize(on_clock_change: false, min_forward: Duration.new(0), min_backward: Duration.new(0))
      super
    end
  end

  # Time jump passed to post-jump callbacks (<tt>rcl_time_jump_t</tt>):
  # +clock_change+ (+:ros_time_no_change+, +:ros_time_activated+,
  # +:ros_time_deactivated+, +:system_time_no_change+) and +delta+ (RbROS2::Duration).
  TimeJump = Struct.new(:clock_change, :delta)

  # Handle of clock jump callbacks (<tt>rclcpp::JumpHandler</tt>).
  class JumpHandler
    # Returned by Clock#create_jump_callback.
  end

  # Drives ROS time of attached clocks from the +/clock+ topic when the
  # node parameter +use_sim_time+ is true (<tt>rclcpp::TimeSource</tt>).
  #
  # Native methods: <tt>attach_node(node)</tt>, +detach_node+,
  # <tt>attach_clock(clock)</tt>, <tt>detach_clock(clock)</tt>,
  # +use_clock_thread?+ / <tt>use_clock_thread=</tt>, +clock_thread_is_joinable?+.
  class TimeSource
    ##
    # :method: attach_node(node)
    # <tt>TimeSource::attachNode(node)</tt>.

    ##
    # :method: detach_node
    # <tt>TimeSource::detachNode()</tt>.

    ##
    # :method: attach_clock(clock)
    # <tt>TimeSource::attachClock(clock)</tt>.

    ##
    # :method: detach_clock(clock)
    # <tt>TimeSource::detachClock(clock)</tt>.

    ##
    # :method: use_clock_thread?
    # <tt>TimeSource::get_use_clock_thread()</tt>.

    ##
    # :method: use_clock_thread=
    # <tt>TimeSource::set_use_clock_thread(bool)</tt>.

    ##
    # :method: clock_thread_is_joinable?
    # <tt>TimeSource::clock_thread_is_joinable()</tt>.

    # Creates a time source, attached to +node+ when given.
    def initialize(node = nil, qos: ClockQoS.new, use_clock_thread: true)
      super()
      native_initialize(node, qos, use_clock_thread)
    end
  end
end
