# frozen_string_literal: true

module RbROS2
  # Timer created by Node#create_wall_timer, Node#create_timer or
  # RbROS2.create_timer (<tt>rclcpp::TimerBase</tt>).
  #
  # Native methods: +cancel+, +reset+, +canceled?+, +ready?+, +steady?+,
  # +time_until_trigger+ (RbROS2::Duration), +clock+, +clear_on_reset_callback+,
  # +call+ (RbROS2::TimerCallData or +nil+ when not ready; <tt>TimerBase::call</tt>),
  # <tt>execute_callback(data)</tt> (<tt>TimerBase::execute_callback</tt>).
  class Timer
    ##
    # :method: cancel
    # <tt>TimerBase::cancel()</tt>.

    ##
    # :method: reset
    # <tt>TimerBase::reset()</tt>.

    ##
    # :method: canceled?
    # <tt>TimerBase::is_canceled()</tt>.

    ##
    # :method: ready?
    # <tt>TimerBase::is_ready()</tt>.

    ##
    # :method: steady?
    # <tt>TimerBase::is_steady()</tt>.

    ##
    # :method: time_until_trigger
    # RbROS2::Duration (<tt>TimerBase::time_until_trigger()</tt>).

    ##
    # :method: clear_on_reset_callback
    # <tt>TimerBase::clear_on_reset_callback()</tt>.

    ##
    # :method: execute_callback(data)
    # Runs the callback with RbROS2::TimerCallData from #call (<tt>TimerBase::execute_callback</tt>).

    # Calls the block with the number of resets on each reset
    # (<tt>TimerBase::set_on_reset_callback</tt>).
    def on_reset(&callback)
      raise ArgumentError, 'block required' unless callback

      native_on_reset(callback)
    end
  end

  # Sleeps at a fixed rate on a clock (<tt>rclcpp::Rate</tt>).
  #
  # Native methods: +sleep+, +reset+, +period+ (RbROS2::Duration), +type+
  # (clock type, <tt>Rate::get_type</tt>).
  class Rate
    ##
    # :method: sleep
    # Sleeps until the next period (<tt>Rate::sleep()</tt>).

    ##
    # :method: reset
    # <tt>Rate::reset()</tt>.

    ##
    # :method: period
    # RbROS2::Duration (<tt>Rate::period()</tt>).

    # +rate+ - frequency in Hz (Numeric) or period (RbROS2::Duration);
    # +clock+ - RbROS2::Clock, system clock when +nil+.
    def initialize(rate, clock = nil)
      super()
      native_initialize(rate, clock || Clock.new(:system_time))
    end
  end

  # Rate on the steady clock (<tt>rclcpp::WallRate</tt>).
  class WallRate < Rate
    # +rate+ - frequency in Hz (Numeric) or period (RbROS2::Duration).
    def initialize(rate)
      super(rate, Clock.new(:steady_time))
    end
  end
end
