# frozen_string_literal: true

module RbROS2
  # Composable nodes: bindings for <tt>rclcpp_components</tt>.
  #
  # A ComponentManager is a node offering the +~/_container/load_node+,
  # +~/_container/unload_node+ and +~/_container/list_nodes+ services
  # (<tt>ros2 component load / unload / list</tt>). It loads C++ components
  # registered with +RCLCPP_COMPONENTS_REGISTER_NODE+ (ament index
  # +rclcpp_components+, +class_loader+) and adds them to its executor:
  #
  #   executor = RbROS2::Executors::SingleThreadedExecutor.new
  #   manager = RbROS2::Components::ComponentManager.new(executor)
  #   executor.add_node(manager)
  #   executor.spin
  #
  # Ruby nodes (RbROS2::Node or Lifecycle::LifecycleNode subclasses with an
  # +initialize(options)+ constructor) become components through a
  # NodeFactoryTemplate returned by an overridden
  # ComponentManager#create_component_factory (see ComponentManager).
  #
  # Methods of ComponentManager and NodeFactory overridden in Ruby subclasses
  # are called by C++. A +StandardError+ (or +NotImplementedError+) raised in
  # them is handled like a <tt>std::exception</tt> thrown by a C++ override
  # (ComponentManagerException like its C++ counterpart: the load request
  # fails with its message); other exceptions propagate.
  module Components
    ##
    # :class: ComponentManagerException
    # <tt>rclcpp_components::ComponentManagerException</tt>: raised by
    # ComponentManager when a component cannot be found, loaded or created.

    # Ruby objects of native component managers and node factories, by the
    # address of their C++ object.
    REGISTRY = ObjectSpace::WeakMap.new
    private_constant :REGISTRY

    # Called by C++ (with the GVL) to run a virtual function: nil when the
    # Ruby object is gone or does not override the method (the C++ base
    # implementation then runs), [result] or [nil, message, manager_error].
    DISPATCH = lambda do |(key, method, args)|
      object = REGISTRY[key]
      object&.__send__(:native_dispatch, method, args)
    end
    private_constant :DISPATCH

    # Registers +object+ for the native object identified by +key+.
    def self.register(key, object)
      REGISTRY[key] = object
    end
    private_class_method :register

    # Runs the block for C++: [result], or [nil, message, true] for a
    # ComponentManagerException and [nil, "Class: message", false] for another
    # StandardError or NotImplementedError (thrown to C++ as a std::exception).
    def self.callback_result
      [yield]
    rescue ComponentManagerException => e
      [nil, e.message, true]
    rescue StandardError, NotImplementedError => e
      # RbROS2::Error carries the what() of a C++ exception already.
      [nil, e.is_a?(Error) ? e.message : "#{e.class}: #{e.message}", false]
    end
    private_class_method :callback_result

    # Keeps the component manager whose library (+class_loader+) holds the
    # code of a C++ component alive while +object+ is used.
    def self.keep_manager(object, manager)
      object.instance_variable_set(:@manager, manager) if manager && object
      object
    end
    private_class_method :keep_manager

    # Opaque node instance of a C++ component
    # (<tt>NodeInstanceWrapper::get_node_instance()</tt>, a
    # <tt>std::shared_ptr<void></tt>). It keeps the component alive.
    class NodeInstance
      # Defined natively; it has no methods.
    end

    # A node created by a NodeFactory (<tt>rclcpp_components::NodeInstanceWrapper</tt>):
    # the node instance and access to its NodeBaseInterface. Created from a
    # Ruby node with <tt>NodeInstanceWrapper.new(node)</tt> (it keeps the node
    # alive) or by the factory of a C++ component.
    class NodeInstanceWrapper
      ##
      # :method: initialize
      # :call-seq: new(node = nil)
      #
      # Wraps +node+ (RbROS2::Node or Lifecycle::LifecycleNode); without a
      # node, an empty wrapper (<tt>NodeInstanceWrapper()</tt>).

      # The wrapped node: the Ruby node, or a NodeInstance for a C++ component;
      # nil when empty (<tt>NodeInstanceWrapper::get_node_instance()</tt>).
      def node_instance
        instance = native_node_instance
        instance.is_a?(NodeInstance) ? Components.send(:keep_manager, instance, @manager) : instance
      end

      # RbROS2::NodeBaseInterface of the node, keeping it alive
      # (<tt>NodeInstanceWrapper::get_node_base_interface()</tt>); accepted by
      # Executor#add_node. Raises RbROS2::Error when empty.
      def node_base_interface
        Components.send(:keep_manager, native_node_base_interface, @manager)
      end
    end

    # Creates the nodes of a component (<tt>rclcpp_components::NodeFactory</tt>).
    # Subclasses override #create_node_instance; factories of C++ components
    # are returned by ComponentManager#create_component_factory.
    class NodeFactory
      # Creates a factory implemented in Ruby (override #create_node_instance).
      def initialize
        super
        Components.send(:register, native_initialize(DISPATCH), self)
      end

      # Creates the node with RbROS2::NodeOptions +options+ and returns its
      # NodeInstanceWrapper (<tt>NodeFactory::create_node_instance</tt>). Raises
      # NotImplementedError unless overridden or the factory of a C++ component.
      def create_node_instance(options)
        Components.send(:keep_manager, native_create_node_instance(options), @manager)
      end

      private

      # Runs create_node_instance for C++ (Components::DISPATCH).
      def native_dispatch(method, args)
        Components.send(:callback_result) do
          wrapper = __send__(method, *args)
          raise TypeError, "#{method} must return a NodeInstanceWrapper" unless wrapper.is_a?(NodeInstanceWrapper)

          wrapper
        end
      end
    end

    # NodeFactory creating nodes of a Ruby class with
    # <tt>node_class.new(options)</tt> (<tt>rclcpp_components::NodeFactoryTemplate<NodeT></tt>);
    # the class (RbROS2::Node or Lifecycle::LifecycleNode subclass) takes the
    # RbROS2::NodeOptions as its only argument:
    #
    #   class Talker < RbROS2::Node
    #     def initialize(options)
    #       super('talker', options: options)
    #     end
    #   end
    #
    #   factory = RbROS2::Components::NodeFactoryTemplate.new(Talker)
    class NodeFactoryTemplate < NodeFactory
      # The node class.
      attr_reader :node_class

      # Factory of +node_class+ nodes.
      def initialize(node_class)
        super()
        @node_class = node_class
      end

      # Creates <tt>node_class.new(options)</tt> wrapped in a NodeInstanceWrapper.
      def create_node_instance(options)
        NodeInstanceWrapper.new(node_class.new(options))
      end
    end
  end
end

require_relative 'component_manager'
