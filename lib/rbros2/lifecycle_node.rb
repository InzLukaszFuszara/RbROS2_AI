# frozen_string_literal: true

module RbROS2
  module Lifecycle
    # Managed node (<tt>rclcpp_lifecycle::LifecycleNode</tt>). Like the C++
    # class it is not an RbROS2::Node, but has the same node API
    # (RbROS2::NodeMethods: topics, services, timers, parameters, graph,
    # callback groups, node interfaces) and can be spun, added to executors and
    # used with parameter clients and actions.
    #
    # Override the transition callbacks (#on_configure, #on_activate, ...) in a
    # subclass, or register blocks with #register_on_configure etc. The
    # +~/change_state+, +~/get_state+, +~/get_available_states+,
    # +~/get_available_transitions+, +~/get_transition_graph+ services and the
    # +~/transition_event+ topic are created unless
    # <tt>enable_communication_interface: false</tt>.
    #
    # Native methods: +current_state+ (State), +available_states+,
    # +available_transitions+, +transition_graph+ (Arrays of State /
    # Transition); protected <tt>add_managed_entity(entity)</tt> and
    # <tt>add_timer_handle(timer)</tt>.
    class LifecycleNode
      ##
      # :method: current_state
      # <tt>LifecycleNode::get_current_state()</tt> -> State.

      ##
      # :method: available_states
      # <tt>LifecycleNode::get_available_states()</tt> -> Array of State.

      ##
      # :method: available_transitions
      # <tt>LifecycleNode::get_available_transitions()</tt> -> Array of Transition.

      ##
      # :method: transition_graph
      # <tt>LifecycleNode::get_transition_graph()</tt> -> Array of Transition.

      ##
      # :method: add_managed_entity
      # :call-seq: add_managed_entity(entity)
      #
      # Activates / deactivates +entity+ (ManagedEntityInterface or
      # LifecyclePublisher) with the node; held weakly
      # (<tt>LifecycleNode::add_managed_entity</tt>, protected).

      ##
      # :method: add_timer_handle
      # :call-seq: add_timer_handle(timer)
      #
      # <tt>LifecycleNode::add_timer_handle</tt> (protected).

      # Creates a lifecycle node named +name+ in +namespace+ with optional
      # RbROS2::NodeOptions. Requires RbROS2.init first.
      def initialize(name, namespace = '', options: nil, enable_communication_interface: true)
        super()
        key = native_initialize(name, namespace, options, enable_communication_interface, DISPATCH)
        Lifecycle.send(:register, key, self)
      end

      # Creates a LifecyclePublisher of +message_type+ on +topic_name+, added to
      # the managed entities (<tt>LifecycleNode::create_publisher</tt>).
      def create_publisher(message_type, topic_name, qos, options: nil)
        type = Message.resolve(message_type)
        native_create_lifecycle_publisher(type, type.type_name, topic_name, QoS.coerce(qos), options)
      end

      # Creates a steady-clock timer calling the block every +period+
      # (<tt>LifecycleNode::create_wall_timer</tt>, no +autostart+ in Jazzy).
      def create_wall_timer(period, group: nil, &)
        super(period, autostart: true, group: group, &)
      end

      # Declares parameters under +namespace+
      # (<tt>LifecycleNode::declare_parameters</tt>, no +ignore_overrides+).
      def declare_parameters(namespace, parameters)
        super(namespace, parameters, ignore_overrides: false)
      end

      # Triggers the transition given as Transition or Integer id and returns
      # the new State; with <tt>with_return_code: true</tt> returns
      # <tt>[State, callback_return]</tt> (<tt>LifecycleNode::trigger_transition</tt>).
      def trigger_transition(transition_or_id, with_return_code: false)
        result(native_trigger_transition(transition_or_id), with_return_code)
      end

      # Primary transition +configure+ (<tt>LifecycleNode::configure</tt>);
      # returns State or <tt>[State, callback_return]</tt>.
      def configure(with_return_code: false)
        result(native_configure, with_return_code)
      end

      # Primary transition +cleanup+ (<tt>LifecycleNode::cleanup</tt>).
      def cleanup(with_return_code: false)
        result(native_cleanup, with_return_code)
      end

      # Primary transition +activate+ (<tt>LifecycleNode::activate</tt>).
      def activate(with_return_code: false)
        result(native_activate, with_return_code)
      end

      # Primary transition +deactivate+ (<tt>LifecycleNode::deactivate</tt>).
      def deactivate(with_return_code: false)
        result(native_deactivate, with_return_code)
      end

      # Primary transition +shutdown+ (<tt>LifecycleNode::shutdown</tt>).
      def shutdown(with_return_code: false)
        result(native_shutdown, with_return_code)
      end

      # Replaces the +on_configure+ callback with the block, called with the
      # previous State and returning +:success+, +:failure+ or +:error+
      # (<tt>LifecycleNode::register_on_configure</tt>). Returns true on success.
      def register_on_configure(&callback)
        native_register_on_configure(transition_callback(callback))
      end

      # <tt>LifecycleNode::register_on_cleanup</tt>.
      def register_on_cleanup(&callback)
        native_register_on_cleanup(transition_callback(callback))
      end

      # <tt>LifecycleNode::register_on_shutdown</tt>.
      def register_on_shutdown(&callback)
        native_register_on_shutdown(transition_callback(callback))
      end

      # <tt>LifecycleNode::register_on_activate</tt> (replaces #on_activate,
      # so managed entities are no longer activated by it).
      def register_on_activate(&callback)
        native_register_on_activate(transition_callback(callback))
      end

      # <tt>LifecycleNode::register_on_deactivate</tt>.
      def register_on_deactivate(&callback)
        native_register_on_deactivate(transition_callback(callback))
      end

      # <tt>LifecycleNode::register_on_error</tt>.
      def register_on_error(&callback)
        native_register_on_error(transition_callback(callback))
      end

      # Called on +configure+ (<tt>LifecycleNodeInterface::on_configure</tt>);
      # returns +:success+, +:failure+ or +:error+.
      def on_configure(_previous_state)
        :success
      end

      # Called on +cleanup+ (<tt>LifecycleNodeInterface::on_cleanup</tt>).
      def on_cleanup(_previous_state)
        :success
      end

      # Called on +shutdown+ (<tt>LifecycleNodeInterface::on_shutdown</tt>).
      def on_shutdown(_previous_state)
        :success
      end

      # Called on +activate+; activates the managed entities
      # (<tt>LifecycleNode::on_activate</tt>): overrides call +super+.
      def on_activate(previous_state)
        native_base_on_activate(previous_state)
      end

      # Called on +deactivate+; deactivates the managed entities
      # (<tt>LifecycleNode::on_deactivate</tt>): overrides call +super+.
      def on_deactivate(previous_state)
        native_base_on_deactivate(previous_state)
      end

      # Called when a transition callback returned +:error+
      # (<tt>LifecycleNodeInterface::on_error</tt>).
      def on_error(_previous_state)
        :success
      end

      private

      def result(state_and_code, with_return_code)
        with_return_code ? state_and_code : state_and_code.first
      end

      def transition_callback(callback)
        raise ArgumentError, 'block required' unless callback

        Lifecycle.send(:transition_callback, callback)
      end
    end
  end
end
