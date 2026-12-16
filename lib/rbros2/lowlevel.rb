# frozen_string_literal: true

module RbROS2
  # Methods shared by RbROS2::WaitSet and RbROS2::ThreadSafeWaitSet
  # (<tt>rclcpp::WaitSetTemplate</tt>).
  module WaitSetMethods
    # Creates a wait set with the given entities on +context+ (global default
    # when +nil+).
    def initialize(subscriptions: [], guard_conditions: [], timers: [], clients: [], services: [], # rubocop:disable Metrics/ParameterLists
                   waitables: [], context: nil)
      super()
      native_initialize(context)
      @entities = ObjectSpace::WeakMap.new
      subscriptions.each { |e| add_subscription(e) }
      guard_conditions.each { |e| add_guard_condition(e) }
      timers.each { |e| add_timer(e) }
      clients.each { |e| add_client(e) }
      services.each { |e| add_service(e) }
      waitables.each { |e| add_waitable(e) }
    end

    # <tt>WaitSet::add_subscription</tt>.
    def add_subscription(subscription) = add(:subscription, subscription)

    # <tt>WaitSet::remove_subscription</tt>.
    def remove_subscription(subscription) = remove(:subscription, subscription)

    # <tt>WaitSet::add_guard_condition</tt>.
    def add_guard_condition(guard_condition) = add(:guard_condition, guard_condition)

    # <tt>WaitSet::remove_guard_condition</tt>.
    def remove_guard_condition(guard_condition) = remove(:guard_condition, guard_condition)

    # <tt>WaitSet::add_timer</tt>.
    def add_timer(timer) = add(:timer, timer)

    # <tt>WaitSet::remove_timer</tt>.
    def remove_timer(timer) = remove(:timer, timer)

    # <tt>WaitSet::add_client</tt> (RbROS2::Client or RbROS2::GenericClient).
    def add_client(client) = add(:client, client)

    # <tt>WaitSet::remove_client</tt>.
    def remove_client(client) = remove(:client, client)

    # <tt>WaitSet::add_waitable</tt> (RbROS2::Waitable).
    def add_waitable(waitable) = add(:waitable, waitable)

    # <tt>WaitSet::remove_waitable</tt>.
    def remove_waitable(waitable) = remove(:waitable, waitable)

    # <tt>WaitSet::add_service</tt>.
    def add_service(service)
      @entities[native_change_service(service, true)] = service
      self
    end

    # <tt>WaitSet::remove_service</tt>.
    def remove_service(service)
      native_change_service(service, false)
      self
    end

    # Removes entities that no longer exist (<tt>WaitSet::prune_deleted_entities</tt>).
    def prune_deleted_entities
      native_prune_deleted_entities
    end

    # Waits at most +timeout+ (RbROS2::Duration, +nil+ = forever) and returns
    # an RbROS2::WaitResult (<tt>WaitSet::wait</tt>). Only the result of the
    # last wait is valid; with a block, the result is yielded and released
    # afterwards and the block value is returned.
    def wait(timeout = nil)
      result = native_wait(timeout)
      result.instance_variable_set(:@wait_set, self)
      return result unless block_given?

      begin
        yield result
      ensure
        native_release
      end
    end

    # Ruby object of a native entity address (internal).
    def entity(address) # :nodoc:
      address && @entities[address]
    end

    private

    # Adds +entity+ of +kind+ and remembers it by native address.
    def add(kind, entity)
      @entities[native_change(kind, entity, true)] = entity
      self
    end

    # Removes +entity+ of +kind+.
    def remove(kind, entity)
      native_change(kind, entity, false)
      self
    end
  end

  # Wait set for single-threaded use (<tt>rclcpp::WaitSet</tt>).
  class WaitSet
    include WaitSetMethods
  end

  # Wait set safe to modify from other threads while waiting
  # (<tt>rclcpp::ThreadSafeWaitSet</tt>).
  class ThreadSafeWaitSet
    include WaitSetMethods
  end

  # Result of WaitSet#wait (<tt>rclcpp::WaitResult</tt>).
  #
  # Native methods: +kind+ (+:ready+, +:timeout+, +:empty+ or +:invalid+ once
  # the wait set waited again or changed), <tt>clear_timer_with_index(index)</tt>.
  class WaitResult
    ##
    # :method: kind
    # +:ready+, +:timeout+, +:empty+, or +:invalid+ once the wait set waited again or changed
    # (<tt>WaitResult::kind()</tt>).

    ##
    # :method: clear_timer_with_index(index)
    # <tt>WaitResult::clear_timer_with_index(index)</tt>.

    # The wait set that produced this result (<tt>WaitResult::get_wait_set</tt>).
    attr_reader :wait_set

    # Next ready subscription or +nil+ (<tt>WaitResult::next_ready_subscription</tt>).
    def next_ready_subscription = wait_set.entity(native_next_ready_subscription)

    # Next ready service or +nil+ (<tt>WaitResult::next_ready_service</tt>).
    def next_ready_service = wait_set.entity(native_next_ready_service)

    # Next ready client or +nil+ (<tt>WaitResult::next_ready_client</tt>).
    def next_ready_client = wait_set.entity(native_next_ready_client)

    # Next ready waitable or +nil+ (<tt>WaitResult::next_ready_waitable</tt>).
    def next_ready_waitable = wait_set.entity(native_next_ready_waitable)

    # <tt>[timer, index]</tt> of the next ready timer at or after
    # +start_index+; timer is +nil+ when none (<tt>WaitResult::peek_next_ready_timer</tt>).
    def peek_next_ready_timer(start_index = 0)
      address, index = native_peek_next_ready_timer(start_index)
      [wait_set.entity(address), index]
    end
  end

  # Condition triggered by user code to wake a wait set (<tt>rclcpp::GuardCondition</tt>).
  #
  # Native methods: +trigger+.
  class GuardCondition
    ##
    # :method: trigger
    # Wakes waiting wait sets (<tt>GuardCondition::trigger()</tt>).

    # Creates a guard condition on +context+ (global default when +nil+).
    def initialize(context = nil)
      super()
      native_initialize(context)
    end

    # Calls the block with the number of triggers, asynchronously; without a
    # block clears the callback (<tt>GuardCondition::set_on_trigger_callback</tt>).
    def on_trigger(&callback)
      native_on_trigger(callback)
    end
  end

  # Base class of waitables implemented in Ruby (<tt>rclcpp::Waitable</tt>).
  # The waitable is ready after #trigger; subclasses override #take_data and
  # #execute, which run on the waiting (or a Ruby worker) thread.
  #
  # Native methods: +trigger+, +number_of_ready_guard_conditions+.
  class Waitable
    ##
    # :method: trigger
    # Marks the waitable ready (triggers its internal guard condition).

    ##
    # :method: number_of_ready_guard_conditions
    # <tt>Waitable::get_number_of_ready_guard_conditions()</tt>.

    # Creates the waitable on +context+ (global default when +nil+).
    def initialize(context = nil)
      super()
      native_initialize(method(:take_data).to_proc, method(:execute).to_proc, context)
    end

    # Returns data passed to #execute (<tt>Waitable::take_data</tt>).
    def take_data
      nil
    end

    # Handles the data taken by #take_data (<tt>Waitable::execute</tt>).
    def execute(_data)
      raise NotImplementedError, "#{self.class}#execute"
    end
  end

  # Memory strategy of an executor (<tt>rclcpp::memory_strategy::MemoryStrategy</tt>),
  # see MemoryStrategies.create_default_strategy and ExecutorOptions#memory_strategy.
  class MemoryStrategy
    # Opaque native object.
  end

  # Memory strategy factories (<tt>rclcpp::memory_strategies</tt>).
  module MemoryStrategies
    ##
    # :singleton-method: create_default_strategy
    # RbROS2::MemoryStrategy (<tt>rclcpp::memory_strategies::create_default_strategy()</tt>).
  end

  # Serialized (CDR) message (<tt>rclcpp::SerializedMessage</tt>).
  #
  # Native methods: +size+, +capacity+, <tt>reserve(capacity)</tt>,
  # +release+ (bytes, leaves the message empty), +to_s+ (bytes).
  class SerializedMessage
    ##
    # :method: reserve(capacity)
    # <tt>SerializedMessage::reserve(capacity)</tt>.

    ##
    # :method: capacity
    # <tt>SerializedMessage::capacity()</tt>.

    # +data+ - String of CDR bytes, initial capacity (Integer) or +nil+.
    def initialize(data = nil)
      super()
      native_initialize(data)
    end
  end

  # Metadata of a received message (<tt>rclcpp::MessageInfo</tt>).
  #
  # Native readers: +source_timestamp+, +received_timestamp+ (nanoseconds),
  # +publication_sequence_number+, +reception_sequence_number+,
  # +publisher_gid+ (Array of bytes), +from_intra_process?+.
  class MessageInfo
    ##
    # :method: received_timestamp
    # <tt>rmw_message_info_t::received_timestamp</tt> (nanoseconds).

    ##
    # :method: publication_sequence_number
    # <tt>rmw_message_info_t::publication_sequence_number</tt>.

    ##
    # :method: reception_sequence_number
    # <tt>rmw_message_info_t::reception_sequence_number</tt>.

    ##
    # :method: publisher_gid
    # <tt>rmw_message_info_t::publisher_gid</tt> (Array of bytes).

    ##
    # :method: from_intra_process?
    # <tt>rmw_message_info_t::from_intra_process</tt>.

    ##
    # :method: source_timestamp
    # <tt>rmw_message_info_t::source_timestamp</tt>.
  end

  # Data returned by Timer#call for Timer#execute_callback.
  class TimerCallData
    # Opaque native object.
  end
end
