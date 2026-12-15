# frozen_string_literal: true

module RbROS2
  # Information about a topic endpoint (<tt>rclcpp::TopicEndpointInfo</tt>).
  #
  # Native readers: +node_name+, +node_namespace+, +topic_type+,
  # +endpoint_type+ (+:publisher+, +:subscription+ or +:invalid+),
  # +endpoint_gid+ (Array of bytes), +qos_profile+ (RbROS2::QoS),
  # +topic_type_hash+ (String such as <tt>"RIHS01_..."</tt>).
  class TopicEndpointInfo
    ##
    # :method: node_namespace
    # <tt>TopicEndpointInfo::node_namespace()</tt>.

    ##
    # :method: topic_type
    # <tt>TopicEndpointInfo::topic_type()</tt>.

    ##
    # :method: endpoint_type
    # +:publisher+, +:subscription+ or +:invalid+ (<tt>TopicEndpointInfo::endpoint_type()</tt>).

    ##
    # :method: endpoint_gid
    # Array of bytes (<tt>TopicEndpointInfo::endpoint_gid()</tt>).

    ##
    # :method: qos_profile
    # RbROS2::QoS (<tt>TopicEndpointInfo::qos_profile()</tt>).

    ##
    # :method: topic_type_hash
    # <tt>TopicEndpointInfo::topic_type_hash()</tt>.

    ##
    # :method: node_name
    # <tt>TopicEndpointInfo::node_name()</tt>.
  end

  # Interface serving the node's <tt>~/get_type_description</tt> service
  # (<tt>rclcpp::node_interfaces::NodeTypeDescriptionsInterface</tt>; no methods).
  class NodeTypeDescriptionsInterface
    # Opaque native object.
  end

  # Settable flag notified on graph changes (<tt>rclcpp::Event</tt>).
  #
  # Native methods: +set+, +check?+, +check_and_clear+ (each returns the
  # previous state).
  class Event
    ##
    # :method: set
    # Sets the event; returns the previous state (<tt>Event::set()</tt>).

    ##
    # :method: check_and_clear
    # Returns the state and clears the event (<tt>Event::check_and_clear()</tt>).

    ##
    # :method: check?
    # <tt>Event::check()</tt>.
  end

  # ROS graph queries of a node (<tt>rclcpp::Node</tt> /
  # <tt>rclcpp_lifecycle::LifecycleNode</tt> graph methods).
  #
  # Native methods: +node_names+, +service_names_and_types+ (Hash name =>
  # types), <tt>get_service_names_and_types_by_node(node_name, namespace)</tt>,
  # <tt>count_publishers(topic)</tt>, <tt>count_subscribers(topic)</tt>,
  # <tt>count_clients(service)</tt>, <tt>count_services(service)</tt>,
  # +graph_event+ (RbROS2::Event), <tt>wait_for_graph_change(event, timeout)</tt>,
  # +node_type_descriptions_interface+ (RbROS2::NodeTypeDescriptionsInterface).
  module NodeMethods
    ##
    # :method: node_type_descriptions_interface
    # RbROS2::NodeTypeDescriptionsInterface (<tt>Node::get_node_type_descriptions_interface()</tt>).

    # Hash of topic name => Array of types (<tt>Node::get_topic_names_and_types</tt>).
    def topic_names_and_types(no_demangle: false)
      native_topic_names_and_types(no_demangle)
    end

    # Array of RbROS2::TopicEndpointInfo (<tt>Node::get_publishers_info_by_topic</tt>).
    def get_publishers_info_by_topic(topic_name, no_mangle: false)
      native_get_publishers_info_by_topic(topic_name, no_mangle)
    end

    # Array of RbROS2::TopicEndpointInfo (<tt>Node::get_subscriptions_info_by_topic</tt>).
    def get_subscriptions_info_by_topic(topic_name, no_mangle: false)
      native_get_subscriptions_info_by_topic(topic_name, no_mangle)
    end
  end

  # Graph queries of <tt>rclcpp::Node</tt> only (also on
  # RbROS2::NodeGraphInterface; not in <tt>rclcpp_lifecycle::LifecycleNode</tt>).
  class Node
    ##
    # :method: get_client_names_and_types_by_node
    # :call-seq: get_client_names_and_types_by_node(node_name, namespace) -> Hash
    #
    # <tt>NodeGraphInterface::get_client_names_and_types_by_node</tt>.

    ##
    # :method: get_publisher_names_and_types_by_node
    # :call-seq: get_publisher_names_and_types_by_node(node_name, namespace) -> Hash
    #
    # <tt>NodeGraphInterface::get_publisher_names_and_types_by_node</tt>.

    ##
    # :method: get_subscriber_names_and_types_by_node
    # :call-seq: get_subscriber_names_and_types_by_node(node_name, namespace) -> Hash
    #
    # <tt>NodeGraphInterface::get_subscriber_names_and_types_by_node</tt>.

    ##
    # :method: node_names_and_namespaces
    # Array of <tt>[name, namespace]</tt> (<tt>NodeGraphInterface::get_node_names_and_namespaces</tt>).

    ##
    # :method: node_names_with_enclaves
    # Array of <tt>[name, namespace, enclave]</tt> (<tt>NodeGraphInterface::get_node_names_with_enclaves</tt>).
  end
end
