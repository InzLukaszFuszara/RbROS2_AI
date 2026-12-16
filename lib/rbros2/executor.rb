# frozen_string_literal: true

module RbROS2
  # Options of an executor (<tt>rclcpp::ExecutorOptions</tt>).
  #
  # Native accessors: +context+ / <tt>context=</tt> (RbROS2::Context),
  # +max_conditions+ / <tt>max_conditions=</tt>.
  class ExecutorOptions
    ##
    # :method: memory_strategy
    # RbROS2::MemoryStrategy (<tt>ExecutorOptions::memory_strategy</tt>).

    ##
    # :method: memory_strategy=
    # Sets <tt>ExecutorOptions::memory_strategy</tt>.

    ##
    # :method: max_conditions=
    # Sets <tt>ExecutorOptions::max_conditions</tt>.

    ##
    # :method: context
    # <tt>ExecutorOptions::context</tt>.

    ##
    # :method: max_conditions
    # <tt>ExecutorOptions::max_conditions</tt>.
  end

  # Group of callbacks executed with a common policy (<tt>rclcpp::CallbackGroup</tt>),
  # created by Node#create_callback_group.
  #
  # Native methods: +type+ (+:mutually_exclusive+ or +:reentrant+),
  # +can_be_taken_from?+, +automatically_add_to_executor_with_node?+, +size+;
  # two objects wrapping the same group are equal (<tt>==</tt>, +eql?+, +hash+).
  class CallbackGroup
    ##
    # :method: can_be_taken_from?
    # Whether the executor may take work from the group (<tt>CallbackGroup::can_be_taken_from()</tt>).

    ##
    # :method: automatically_add_to_executor_with_node?
    # <tt>CallbackGroup::automatically_add_to_executor_with_node()</tt>.

    ##
    # :method: eql?(other)
    # +true+ when both objects wrap the same native group.

    ##
    # :method: type
    # <tt>CallbackGroup::type()</tt>.

    ##
    # :method: size
    # Number of entities in the group (<tt>CallbackGroup::size()</tt>).
  end

  # Base class of executors (<tt>rclcpp::Executor</tt>); use one of
  # RbROS2::Executors. Spinning methods release the GVL and are cancelled by
  # Ruby interrupts. Errors raised by callbacks stop spinning and are re-raised
  # by the spinning method.
  #
  # Native methods: +all_callback_groups+, +manually_added_callback_groups+,
  # +automatically_added_callback_groups_from_nodes+ (Arrays of
  # RbROS2::CallbackGroup), +spin+, <tt>spin_all(max_duration)</tt>,
  # <tt>spin_node_some(node)</tt>, <tt>spin_node_all(node, max_duration)</tt>,
  # +cancel+, +spinning?+.
  class Executor
    ##
    # :method: cancel
    # Stops a running spin (<tt>Executor::cancel()</tt>).

    ##
    # :method: spinning?
    # <tt>Executor::is_spinning()</tt>.

    ##
    # :method: spin_node_some(node)
    # Adds +node+, executes ready work, removes +node+ (<tt>Executor::spin_node_some</tt>).

    ##
    # :method: spin_node_all(node, max_duration)
    # Adds +node+, executes work until none is ready or +max_duration+ passes (<tt>Executor::spin_node_all</tt>).

    ##
    # :method: all_callback_groups
    # Array of RbROS2::CallbackGroup (<tt>Executor::get_all_callback_groups()</tt>).

    ##
    # :method: manually_added_callback_groups
    # Array of RbROS2::CallbackGroup (<tt>Executor::get_manually_added_callback_groups()</tt>).

    ##
    # :method: automatically_added_callback_groups_from_nodes
    # Array of RbROS2::CallbackGroup (<tt>Executor::get_automatically_added_callback_groups_from_nodes()</tt>).

    # Adds the callback groups of +node+ (<tt>Executor::add_node</tt>);
    # +node+ is an RbROS2::Node, Lifecycle::LifecycleNode or
    # RbROS2::NodeBaseInterface (e.g. of a component's
    # Components::NodeInstanceWrapper).
    def add_node(node, notify = true) # rubocop:disable Style/OptionalBooleanParameter
      native_add_node(node, notify)
    end

    # <tt>Executor::remove_node</tt>.
    def remove_node(node, notify = true) # rubocop:disable Style/OptionalBooleanParameter
      native_remove_node(node, notify)
    end

    # Adds +group+ of +node+ (<tt>Executor::add_callback_group</tt>).
    def add_callback_group(group, node, notify = true) # rubocop:disable Style/OptionalBooleanParameter
      native_add_callback_group(group, node, notify)
    end

    # <tt>Executor::remove_callback_group</tt>.
    def remove_callback_group(group, notify = true) # rubocop:disable Style/OptionalBooleanParameter
      native_remove_callback_group(group, notify)
    end

    # Executes ready work, for at most +max_duration+ (RbROS2::Duration,
    # +nil+ = no limit) (<tt>Executor::spin_some</tt>).
    def spin_some(max_duration = nil)
      native_spin_some(max_duration)
    end

    # Waits at most +timeout+ (+nil+ = forever) and executes one piece of
    # work (<tt>Executor::spin_once</tt>).
    def spin_once(timeout = nil)
      native_spin_once(timeout)
    end

    # Adds +node+, executes one piece of work and removes it
    # (<tt>Executor::spin_node_once</tt>).
    def spin_node_once(node, timeout = nil)
      native_spin_node_once(node, timeout)
    end

    # Spins until +future+ (RbROS2::Future) completes or +timeout+ passes;
    # returns +:success+, +:interrupted+ or +:timeout+
    # (<tt>Executor::spin_until_future_complete</tt>).
    def spin_until_future_complete(future, timeout = nil)
      native_spin_until_future_complete(future, timeout)
    end
  end

  # Executor implementations (<tt>rclcpp::executors</tt>).
  module Executors
    # <tt>rclcpp::executors::SingleThreadedExecutor</tt>.
    class SingleThreadedExecutor < Executor
      # +options+ - RbROS2::ExecutorOptions.
      def initialize(options = nil)
        super()
        native_initialize(:single_threaded, options, 0, false, nil, false)
      end
    end

    # <tt>rclcpp::executors::MultiThreadedExecutor</tt>. Callbacks run on
    # rclcpp threads are executed by Ruby worker threads, one per busy rclcpp
    # thread: callbacks of different groups (or of a reentrant group) run
    # concurrently, interleaved by the GVL like other Ruby threads, so a
    # callback may wait for another Ruby callback of the same process.
    class MultiThreadedExecutor < Executor
      # +number_of_threads+ - 0 uses the number of CPU cores;
      # +timeout+ - RbROS2::Duration waiting for work (+nil+ = forever).
      def initialize(options = nil, number_of_threads = 0, yield_before_execute: false, timeout: nil)
        super()
        native_initialize(:multi_threaded, options, number_of_threads, yield_before_execute, timeout, false)
      end

      # <tt>MultiThreadedExecutor::get_number_of_threads()</tt>.
      def number_of_threads
        native_number_of_threads
      end
    end

    # <tt>rclcpp::executors::StaticSingleThreadedExecutor</tt>.
    class StaticSingleThreadedExecutor < Executor
      # +options+ - RbROS2::ExecutorOptions.
      def initialize(options = nil)
        super()
        native_initialize(:static_single_threaded, options, 0, false, nil, false)
      end
    end

    # <tt>rclcpp::experimental::executors::EventsExecutor</tt> with its default
    # events queue.
    class EventsExecutor < Executor
      # +execute_timers_separate_thread+ - run timers on an rclcpp thread.
      def initialize(options = nil, execute_timers_separate_thread: false)
        super()
        native_initialize(:events, options, 0, false, nil, execute_timers_separate_thread)
      end
    end
  end

  # Callback groups of a node (<tt>rclcpp::Node</tt>).
  module NodeMethods
    # Creates a callback group of +type+ (+:mutually_exclusive+ or
    # +:reentrant+) (<tt>Node::create_callback_group</tt>).
    def create_callback_group(type, automatically_add_to_executor_with_node: true)
      native_create_callback_group(type, automatically_add_to_executor_with_node)
    end

    # Yields each callback group of the node (<tt>Node::for_each_callback_group</tt>).
    def for_each_callback_group(&)
      native_callback_groups.each(&)
    end
  end
end
