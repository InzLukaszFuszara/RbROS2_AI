# frozen_string_literal: true

require 'weakref'

module RbROS2
  module Components
    # Node loading components on request (<tt>rclcpp_components::ComponentManager</tt>),
    # a subclass of RbROS2::Node. It offers the +~/_container/load_node+,
    # +~/_container/unload_node+ and +~/_container/list_nodes+ services
    # (+composition_interfaces+) and adds loaded nodes to its executor, which
    # it holds weakly (keep a reference to the executor, as in C++).
    #
    # Subclasses customize it by overriding the virtual functions of the C++
    # class; overrides are called by C++ and +super+ runs the C++ base
    # implementation. To load Ruby nodes by package and plugin name:
    #
    #   class Container < RbROS2::Components::ComponentManager
    #     def get_component_resources(package_name, resource_index = 'rclcpp_components')
    #       return [['ruby_demo::Talker', '']] if package_name == 'ruby_demo'
    #
    #       super
    #     end
    #
    #     def create_component_factory(resource)
    #       return NodeFactoryTemplate.new(Talker) if resource.first == 'ruby_demo::Talker'
    #
    #       super
    #     end
    #   end
    #
    # Protected methods overridable the same way: #create_node_options,
    # #add_node_to_executor, #remove_node_from_executor, #on_load_node,
    # #on_unload_node, #on_list_nodes.
    class ComponentManager
      # Service types of the service callbacks.
      SERVICES = {
        on_load_node: 'composition_interfaces/srv/LoadNode',
        on_unload_node: 'composition_interfaces/srv/UnloadNode',
        on_list_nodes: 'composition_interfaces/srv/ListNodes'
      }.freeze
      private_constant :SERVICES

      # Creates the manager node +node_name+ adding components to +executor+
      # (an RbROS2::Executor or nil, held weakly); without +options+, the C++
      # defaults: no parameter services and no parameter event publisher
      # (<tt>ComponentManager(executor, node_name, node_options)</tt>).
      def initialize(executor = nil, node_name = 'ComponentManager', options: nil)
        @executor = executor && WeakRef.new(executor)
        super(node_name, options: options)
      end

      # Sets the executor components are added to, held weakly
      # (<tt>ComponentManager::set_executor</tt>).
      def executor=(executor)
        @executor = executor && WeakRef.new(executor)
        native_set_executor(executor)
      end

      # Components of +package_name+ in the ament +resource_index+:
      # Array of <tt>[class_name, library_path]</tt>; raises
      # ComponentManagerException when the package has none
      # (<tt>ComponentManager::get_component_resources</tt>).
      def get_component_resources(package_name, resource_index = 'rclcpp_components')
        native_base_get_component_resources(package_name, resource_index)
      end

      # NodeFactory of the component <tt>resource = [class_name, library_path]</tt>
      # loaded with +class_loader+, or nil when the library has no such class;
      # raises ComponentManagerException when the library cannot be loaded
      # (<tt>ComponentManager::create_component_factory</tt>).
      def create_component_factory(resource)
        Components.send(:keep_manager, native_base_create_component_factory(resource.to_a), self)
      end

      protected

      # The executor given to ::new or #executor=, nil once collected
      # (<tt>ComponentManager::executor_</tt>).
      def executor
        @executor&.__getobj__
      rescue WeakRef::RefError
        nil
      end

      # Loaded components: Hash of unique id => NodeInstanceWrapper
      # (a copy of <tt>ComponentManager::node_wrappers_</tt>).
      def node_wrappers
        native_node_wrappers.transform_values { |wrapper| Components.send(:keep_manager, wrapper, self) }
      end

      # RbROS2::NodeOptions of a component from the +LoadNode+ request:
      # parameters, remapping rules, node name and namespace, extra arguments
      # (<tt>ComponentManager::create_node_options</tt>).
      def create_node_options(request)
        native_base_create_node_options(request.to_h)
      end

      # Adds the component +node_id+ to the executor
      # (<tt>ComponentManager::add_node_to_executor</tt>).
      def add_node_to_executor(node_id)
        native_base_add_node_to_executor(node_id)
      end

      # Removes the component +node_id+ from the executor
      # (<tt>ComponentManager::remove_node_from_executor</tt>).
      def remove_node_from_executor(node_id)
        native_base_remove_node_from_executor(node_id)
      end

      # +~/_container/load_node+ callback: loads the component and fills the
      # +LoadNode+ +response+ (<tt>ComponentManager::on_load_node</tt>).
      # +request_header+ is an RbROS2::RequestId.
      def on_load_node(request_header, request, response)
        assign(response, native_base_on_load_node(request_header&.to_a, request.to_h, response.to_h))
      end

      # +~/_container/unload_node+ callback (<tt>ComponentManager::on_unload_node</tt>).
      def on_unload_node(request_header, request, response)
        assign(response, native_base_on_unload_node(request_header&.to_a, request.to_h, response.to_h))
      end

      # +~/_container/list_nodes+ callback (<tt>ComponentManager::on_list_nodes</tt>).
      def on_list_nodes(request_header, request, response)
        assign(response, native_base_on_list_nodes(request_header&.to_a, request.to_h, response.to_h))
      end

      private

      # Creates the native manager (called by RbROS2::Node#initialize).
      def native_initialize(name, _namespace, options)
        key = native_initialize_manager(manager_kind, executor, name, options, DISPATCH)
        Components.send(:register, key, self)
      end

      # Native manager kind (ComponentManagerIsolated: its executor).
      def manager_kind
        :plain
      end

      # Copies the fields of +values+ into the +response+ message.
      def assign(response, values)
        values.each { |name, value| response.public_send(:"#{name}=", value) }
        response
      end

      # Runs an overridden virtual function for C++ (Components::DISPATCH);
      # nil when +method+ is not overridden.
      def native_dispatch(method, args)
        return if self.class.instance_method(method).owner == ComponentManager

        Components.send(:callback_result) { dispatch_call(method, args) }
      end

      def dispatch_call(method, args)
        case method
        when :get_component_resources then checked_resources(get_component_resources(*args))
        when :create_component_factory then checked_factory(create_component_factory(*args))
        when :create_node_options then checked_options(create_node_options(load_request(args.first)))
        when :add_node_to_executor, :remove_node_from_executor then __send__(method, *args) && nil
        else dispatch_service(method, *args)
        end
      end

      def dispatch_service(method, header, request, response)
        type = ServiceDefinition.load(SERVICES.fetch(method))
        response = type::Response.new(**response)
        __send__(method, header && RequestId.new(*header), type::Request.new(**request), response)
        response.to_h
      end

      def load_request(values)
        ServiceDefinition.load(SERVICES[:on_load_node])::Request.new(**values)
      end

      def checked_resources(value)
        Array(value).map { |name, path| [String(name), String(path)] }
      end

      def checked_factory(value)
        return value if value.nil? || value.is_a?(NodeFactory)

        raise TypeError, "create_component_factory must return a NodeFactory or nil, not #{value.class}"
      end

      def checked_options(value)
        return value if value.is_a?(NodeOptions)

        raise TypeError, "create_node_options must return an RbROS2::NodeOptions, not #{value.class}"
      end
    end

    # ComponentManager running each component on its own executor of
    # +executor_class+ in a dedicated thread
    # (<tt>rclcpp_components::ComponentManagerIsolated<ExecutorT></tt>).
    # +executor_class+ is one of the RbROS2::Executors classes; the executor
    # given to ::new only spins the manager itself. Components implemented in
    # Ruby run their callbacks in Ruby worker threads (see
    # Executors::MultiThreadedExecutor).
    class ComponentManagerIsolated < ComponentManager
      # Executor classes and the C++ executors they stand for.
      EXECUTOR_KINDS = {
        Executors::SingleThreadedExecutor => :single_threaded,
        Executors::MultiThreadedExecutor => :multi_threaded,
        Executors::StaticSingleThreadedExecutor => :static_single_threaded,
        Executors::EventsExecutor => :events
      }.freeze

      # Like ComponentManager.new; components get a new +executor_class+
      # executor (created with default arguments).
      def initialize(executor = nil, node_name = 'ComponentManager', options: nil,
                     executor_class: Executors::SingleThreadedExecutor)
        @executor_kind = EXECUTOR_KINDS.fetch(executor_class) do
          raise ArgumentError, "unsupported executor class: #{executor_class}"
        end
        super(executor, node_name, options: options)
      end

      private

      def manager_kind
        @executor_kind
      end
    end
  end
end
