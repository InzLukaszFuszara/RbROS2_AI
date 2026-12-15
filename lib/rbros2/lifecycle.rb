# frozen_string_literal: true

module RbROS2
  # Managed (lifecycle) nodes: bindings for <tt>rclcpp_lifecycle</tt>.
  #
  #   class Talker < RbROS2::Lifecycle::LifecycleNode
  #     def on_configure(_previous_state)
  #       @publisher = create_publisher('std_msgs/msg/String', 'chatter', 10)
  #       :success
  #     end
  #   end
  #
  #   node = Talker.new('talker')
  #   node.configure
  #   node.activate  # activates @publisher (a managed entity)
  #
  # Transition callbacks return +:success+, +:failure+ or +:error+
  # (<tt>LifecycleNodeInterface::CallbackReturn</tt>). A +StandardError+ (or
  # +NotImplementedError+) raised in a callback or a managed entity is handled
  # like a <tt>std::exception</tt> thrown in C++: +rclcpp_lifecycle+ logs it
  # and the transition continues with +:error+. Other exceptions (+Interrupt+,
  # +SystemExit+, ...) propagate out of the transition method.
  module Lifecycle
    # Ruby objects of native lifecycle nodes and managed entities, by the
    # address of their C++ object.
    REGISTRY = ObjectSpace::WeakMap.new
    private_constant :REGISTRY

    # Runs the block for C++: [result], or "Class: message" for a StandardError
    # or NotImplementedError (thrown to C++ as a std::exception; other
    # exceptions propagate, like C++ exceptions not derived from std::exception).
    def self.callback_result
      [yield]
    rescue StandardError, NotImplementedError => e
      # RbROS2::Error carries the what() of a C++ exception already.
      e.is_a?(Error) ? e.message : "#{e.class}: #{e.message}"
    end
    private_class_method :callback_result

    # Called by C++ (from any thread, with the GVL) to run a virtual function
    # overridden in Ruby; nil when the Ruby object no longer exists.
    DISPATCH = lambda do |(key, method, argument)|
      object = REGISTRY[key]
      next unless object

      callback_result { argument.nil? ? object.__send__(method) : object.__send__(method, argument) }
    end
    private_constant :DISPATCH

    # Registers +object+ for the native object identified by +key+.
    def self.register(key, object)
      REGISTRY[key] = object
    end
    private_class_method :register

    # Wraps a transition callback block for C++.
    def self.transition_callback(block)
      ->(state) { callback_result { block.call(state) } }
    end
    private_class_method :transition_callback

    # Lifecycle state (<tt>rclcpp_lifecycle::State</tt>); ids are the
    # +lifecycle_msgs/msg/State+ constants.
    #
    # Native methods: <tt>new(id = nil, label = nil)</tt> (<tt>State()</tt> or
    # <tt>State(id, label)</tt>), +id+, +label+, +dup+ (copy constructor).
    class State
      ##
      # :method: id
      # <tt>State::id()</tt> -> Integer.

      ##
      # :method: label
      # <tt>State::label()</tt> -> String.
    end

    # Lifecycle transition (<tt>rclcpp_lifecycle::Transition</tt>); ids are the
    # +lifecycle_msgs/msg/Transition+ constants.
    #
    # Native methods: <tt>new(id, label = '', start_state = nil, goal_state = nil)</tt>,
    # +id+, +label+, +start_state+, +goal_state+ (State), +dup+.
    class Transition
      ##
      # :method: id
      # <tt>Transition::id()</tt> -> Integer.

      ##
      # :method: label
      # <tt>Transition::label()</tt> -> String.

      ##
      # :method: start_state
      # <tt>Transition::start_state()</tt> -> State.

      ##
      # :method: goal_state
      # <tt>Transition::goal_state()</tt> -> State.
    end

    # Entity activated and deactivated with a lifecycle node
    # (<tt>rclcpp_lifecycle::ManagedEntityInterface</tt>). Subclass it,
    # override #on_activate and #on_deactivate, and pass an instance to
    # LifecycleNode#add_managed_entity; keep a reference to it (the node holds
    # it weakly, like the C++ <tt>weak_ptr</tt>).
    class ManagedEntityInterface
      # Creates the native entity calling #on_activate / #on_deactivate.
      def initialize
        super
        Lifecycle.send(:register, native_initialize(DISPATCH), self)
      end

      # <tt>ManagedEntityInterface::on_activate()</tt> (pure virtual).
      def on_activate
        raise NotImplementedError, "#{self.class}#on_activate"
      end

      # <tt>ManagedEntityInterface::on_deactivate()</tt> (pure virtual).
      def on_deactivate
        raise NotImplementedError, "#{self.class}#on_deactivate"
      end
    end

    # Managed entity remembering whether it is active
    # (<tt>rclcpp_lifecycle::SimpleManagedEntity</tt>). Subclasses overriding
    # #on_activate / #on_deactivate call +super+.
    #
    # Native methods: +activated?+ (<tt>SimpleManagedEntity::is_activated()</tt>).
    class SimpleManagedEntity < ManagedEntityInterface
      # <tt>SimpleManagedEntity::on_activate()</tt>.
      def on_activate
        native_base_on_activate
      end

      # <tt>SimpleManagedEntity::on_deactivate()</tt>.
      def on_deactivate
        native_base_on_deactivate
      end
    end

    # Publisher of a lifecycle node (<tt>rclcpp_lifecycle::LifecyclePublisher</tt>),
    # created by LifecycleNode#create_publisher: a managed entity that
    # publishes only while activated.
    #
    # Native methods: +on_activate+, +on_deactivate+, +activated?+
    # (<tt>LifecyclePublisher::is_activated()</tt>).
    class LifecyclePublisher < Publisher
      # Publishes like Publisher#publish while activated; otherwise logs a
      # warning once and drops the message (<tt>LifecyclePublisher::publish</tt>).
      def publish(message)
        super if native_publish_allowed
      end
    end
  end
end

require_relative 'lifecycle_node'
