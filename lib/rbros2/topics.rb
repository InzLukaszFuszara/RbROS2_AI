# frozen_string_literal: true

module RbROS2
  # Publisher options (<tt>rclcpp::PublisherOptions</tt>).
  class PublisherOptions
    ##
    # :method: qos_overriding_options
    # RbROS2::QosOverridingOptions (<tt>PublisherOptions::qos_overriding_options</tt>).

    ##
    # :method: qos_overriding_options=
    # Sets <tt>PublisherOptions::qos_overriding_options</tt>.

    ##
    # :method: require_unique_network_flow_endpoints=
    # Sets <tt>PublisherOptions::require_unique_network_flow_endpoints</tt>.

    ##
    # :method: event_callbacks
    # Hash of event callbacks: +:deadline+, +:liveliness+, +:incompatible_qos+,
    # +:incompatible_type+, +:matched+ (and +:message_lost+ in
    # SubscriptionOptions); each Proc receives a Hash of status counts
    # (<tt>PublisherEventCallbacks</tt> / <tt>SubscriptionEventCallbacks</tt>).

    ##
    # :method: event_callbacks=
    # Sets the event callbacks from a Hash.

    ##
    # :method: require_unique_network_flow_endpoints
    # +:not_required+, +:strictly_required+, +:optionally_required+ or
    # +:system_default+ (also in SubscriptionOptions, with <tt>=</tt>).

    ##
    # :method: use_default_callbacks?
    # <tt>PublisherOptions::use_default_callbacks</tt>.

    ##
    # :method: use_default_callbacks=
    # Sets <tt>PublisherOptions::use_default_callbacks</tt>.

    ##
    # :method: use_intra_process_comm
    # +:enable+, +:disable+ or +:node_default+.

    ##
    # :method: use_intra_process_comm=
    # Sets <tt>PublisherOptions::use_intra_process_comm</tt>.

    ##
    # :method: callback_group
    # RbROS2::CallbackGroup or +nil+ (<tt>PublisherOptions::callback_group</tt>).

    ##
    # :method: callback_group=
    # Sets <tt>PublisherOptions::callback_group</tt>.
  end

  # Subscription options (<tt>rclcpp::SubscriptionOptions</tt>); also has
  # +use_default_callbacks?+ / <tt>=</tt>, +use_intra_process_comm+ / <tt>=</tt>
  # and +callback_group+ / <tt>=</tt>.
  class SubscriptionOptions
    ##
    # :method: topic_stats_options=
    # Copies an RbROS2::TopicStatisticsOptions in (<tt>SubscriptionOptions::topic_stats_options</tt>).

    ##
    # :method: content_filter_options=
    # Copies an RbROS2::ContentFilterOptions in (<tt>SubscriptionOptions::content_filter_options</tt>).

    ##
    # :method: qos_overriding_options
    # RbROS2::QosOverridingOptions (<tt>SubscriptionOptions::qos_overriding_options</tt>).

    ##
    # :method: qos_overriding_options=
    # Sets <tt>SubscriptionOptions::qos_overriding_options</tt>.

    ##
    # :method: require_unique_network_flow_endpoints=
    # Sets <tt>SubscriptionOptions::require_unique_network_flow_endpoints</tt>.

    ##
    # :method: ignore_local_publications?
    # <tt>SubscriptionOptions::ignore_local_publications</tt>.

    ##
    # :method: ignore_local_publications=
    # Sets <tt>SubscriptionOptions::ignore_local_publications</tt>.

    ##
    # :method: topic_stats_options
    # RbROS2::TopicStatisticsOptions sharing this object's memory (changes
    # apply); <tt>topic_stats_options=</tt> copies one in.

    ##
    # :method: content_filter_options
    # RbROS2::ContentFilterOptions sharing this object's memory;
    # <tt>content_filter_options=</tt> copies one in.
  end

  # Topic statistics settings of a subscription
  # (<tt>SubscriptionOptionsBase::TopicStatisticsOptions</tt>): +state+
  # (+:enable+, +:disable+, +:node_default+), +publish_topic+,
  # +publish_period+ (RbROS2::Duration, millisecond precision), +qos+;
  # each with <tt>=</tt>.
  class TopicStatisticsOptions
    ##
    # :method: state=
    # Sets <tt>TopicStatisticsOptions::state</tt>.

    ##
    # :method: publish_topic
    # <tt>TopicStatisticsOptions::publish_topic</tt>.

    ##
    # :method: publish_topic=
    # Sets <tt>TopicStatisticsOptions::publish_topic</tt>.

    ##
    # :method: publish_period
    # RbROS2::Duration (<tt>TopicStatisticsOptions::publish_period</tt>).

    ##
    # :method: publish_period=
    # Sets <tt>TopicStatisticsOptions::publish_period</tt> (millisecond precision).

    ##
    # :method: qos
    # RbROS2::QoS (<tt>TopicStatisticsOptions::qos</tt>).

    ##
    # :method: qos=
    # Sets <tt>TopicStatisticsOptions::qos</tt>.

    ##
    # :method: state
    # <tt>TopicStatisticsOptions::state</tt>.
  end

  # Content filter of a subscription (<tt>rclcpp::ContentFilterOptions</tt>):
  # +filter_expression+ and +expression_parameters+ (with <tt>=</tt>).
  class ContentFilterOptions
    ##
    # :method: filter_expression=
    # Sets <tt>ContentFilterOptions::filter_expression</tt>.

    ##
    # :method: expression_parameters
    # Array of String (<tt>ContentFilterOptions::expression_parameters</tt>).

    ##
    # :method: expression_parameters=
    # Sets <tt>ContentFilterOptions::expression_parameters</tt>.

    ##
    # :method: filter_expression
    # <tt>ContentFilterOptions::filter_expression</tt>.
  end

  # Network flow endpoint of a publisher or subscription
  # (<tt>rclcpp::NetworkFlowEndpoint</tt>): +transport_protocol+,
  # +internet_protocol+, +transport_port+, +flow_label+, +dscp+,
  # +internet_address+, <tt>==</tt>.
  class NetworkFlowEndpoint
    ##
    # :method: transport_protocol
    # <tt>NetworkFlowEndpoint::transport_protocol()</tt>.

    ##
    # :method: internet_protocol
    # <tt>NetworkFlowEndpoint::internet_protocol()</tt>.

    ##
    # :method: transport_port
    # <tt>NetworkFlowEndpoint::transport_port()</tt>.

    ##
    # :method: flow_label
    # <tt>NetworkFlowEndpoint::flow_label()</tt>.

    ##
    # :method: dscp
    # <tt>NetworkFlowEndpoint::dscp()</tt>.

    ##
    # :method: internet_address
    # <tt>NetworkFlowEndpoint::internet_address()</tt>.
  end

  # Publisher created by Node#create_publisher (<tt>rclcpp::Publisher</tt>).
  #
  # Native methods: +can_loan_messages?+, +network_flow_endpoints+ (Array of
  # RbROS2::NetworkFlowEndpoint), +topic_name+, +subscription_count+,
  # +intra_process_subscription_count+, +actual_qos+, +assert_liveliness+,
  # +gid+ (Array of bytes), +queue_size+, +durability_transient_local?+.
  class Publisher
    ##
    # :method: can_loan_messages?
    # <tt>PublisherBase::can_loan_messages()</tt>.

    ##
    # :method: network_flow_endpoints
    # Array of RbROS2::NetworkFlowEndpoint (<tt>PublisherBase::get_network_flow_endpoints()</tt>).

    ##
    # :method: topic_name
    # <tt>PublisherBase::get_topic_name()</tt>.

    ##
    # :method: subscription_count
    # <tt>PublisherBase::get_subscription_count()</tt>.

    ##
    # :method: intra_process_subscription_count
    # <tt>PublisherBase::get_intra_process_subscription_count()</tt>.

    ##
    # :method: actual_qos
    # RbROS2::QoS (<tt>PublisherBase::get_actual_qos()</tt>).

    ##
    # :method: assert_liveliness
    # <tt>PublisherBase::assert_liveliness()</tt>.

    ##
    # :method: gid
    # Array of bytes (<tt>PublisherBase::get_gid()</tt>).

    ##
    # :method: queue_size
    # <tt>PublisherBase::get_queue_size()</tt>.

    ##
    # :method: durability_transient_local?
    # <tt>PublisherBase::is_durability_transient_local()</tt>.

    # Message class published by this publisher.
    attr_reader :message_type

    # Publishes +message+: an instance of #message_type, an
    # RbROS2::SerializedMessage or an RbROS2::LoanedMessage (which becomes
    # invalid) (<tt>Publisher::publish</tt>).
    def publish(message)
      case message
      when SerializedMessage then native_publish(message)
      when LoanedMessage then message.send(:publish_by, self)
      when message_type then native_publish(message.serialize)
      else raise TypeError, "expected #{message_type}, got #{message.class}"
      end
    end

    # Borrows a message from the middleware, or allocates one when loans are
    # unsupported (<tt>Publisher::borrow_loaned_message</tt>).
    def borrow_loaned_message
      handle = can_loan_messages? ? native_borrow_loaned_message(message_type.native_type) : nil
      LoanedMessage.new(message_type, handle)
    end

    # Calls the block with the number of new +event_type+ events (+:deadline+,
    # +:liveliness+, +:incompatible_qos+, +:incompatible_type+, +:matched+)
    # from a middleware thread, asynchronously
    # (<tt>PublisherBase::set_on_new_qos_event_callback</tt>).
    def on_new_qos_event(event_type, &callback)
      raise ArgumentError, 'block required' unless callback

      native_on_new_qos_event(event_type, callback)
    end

    # <tt>PublisherBase::clear_on_new_qos_event_callback</tt>.
    def clear_on_new_qos_event_callback(event_type)
      native_on_new_qos_event(event_type, nil)
    end

    # Waits until all published messages are acknowledged; +timeout+ is an
    # RbROS2::Duration or +nil+ (forever).
    def wait_for_all_acked(timeout = nil)
      native_wait_for_all_acked(timeout)
    end
  end

  # Subscription created by Node#create_subscription (<tt>rclcpp::Subscription</tt>).
  #
  # Native methods: +topic_name+, +actual_qos+, +publisher_count+,
  # +serialized?+, +can_loan_messages?+, +content_filter+
  # (RbROS2::ContentFilterOptions), +cft_enabled?+, +network_flow_endpoints+.
  class Subscription
    ##
    # :method: topic_name
    # <tt>SubscriptionBase::get_topic_name()</tt>.

    ##
    # :method: actual_qos
    # RbROS2::QoS (<tt>SubscriptionBase::get_actual_qos()</tt>).

    ##
    # :method: publisher_count
    # <tt>SubscriptionBase::get_publisher_count()</tt>.

    ##
    # :method: serialized?
    # <tt>SubscriptionBase::is_serialized()</tt>.

    ##
    # :method: can_loan_messages?
    # <tt>SubscriptionBase::can_loan_messages()</tt>.

    ##
    # :method: content_filter
    # RbROS2::ContentFilterOptions (<tt>SubscriptionBase::get_content_filter()</tt>).

    ##
    # :method: cft_enabled?
    # <tt>SubscriptionBase::is_cft_enabled()</tt>.

    ##
    # :method: network_flow_endpoints
    # Array of RbROS2::NetworkFlowEndpoint (<tt>SubscriptionBase::get_network_flow_endpoints()</tt>).

    # Message class received by this subscription.
    attr_reader :message_type

    # Takes a message directly (<tt>Subscription::take</tt>); returns
    # <tt>[message, message_info]</tt> or +nil+.
    def take
      bytes, info = native_take
      bytes && [message_type.deserialize(bytes), info]
    end

    # Sets the content filter (<tt>SubscriptionBase::set_content_filter</tt>).
    def set_content_filter(filter_expression, expression_parameters = [])
      native_set_content_filter(filter_expression, expression_parameters)
    end

    # Takes a serialized message (<tt>SubscriptionBase::take_serialized</tt>);
    # returns <tt>[serialized_message, message_info]</tt> or +nil+.
    def take_serialized
      native_take_serialized
    end

    # Calls the block with the number of new messages from a middleware
    # thread, asynchronously (<tt>SubscriptionBase::set_on_new_message_callback</tt>).
    def on_new_message(&callback)
      raise ArgumentError, 'block required' unless callback

      native_on_new_message(callback)
    end

    # <tt>SubscriptionBase::clear_on_new_message_callback</tt>.
    def clear_on_new_message_callback
      native_on_new_message(nil)
    end

    # As Publisher#on_new_qos_event, also with +:message_lost+
    # (<tt>SubscriptionBase::set_on_new_qos_event_callback</tt>).
    def on_new_qos_event(event_type, &callback)
      raise ArgumentError, 'block required' unless callback

      native_on_new_qos_event(event_type, callback)
    end

    # <tt>SubscriptionBase::clear_on_new_qos_event_callback</tt>.
    def clear_on_new_qos_event_callback(event_type)
      native_on_new_qos_event(event_type, nil)
    end
  end

  # Publisher of serialized messages created by Node#create_generic_publisher
  # (<tt>rclcpp::GenericPublisher</tt>).
  class GenericPublisher < Publisher
    # Publishes +message+ (RbROS2::SerializedMessage or String of CDR bytes)
    # (<tt>GenericPublisher::publish</tt>).
    def publish(message)
      native_publish(message)
    end

    # <tt>GenericPublisher::publish_as_loaned_msg</tt>.
    def publish_as_loaned_msg(message)
      native_publish_as_loaned_msg(message)
    end
  end

  # Subscription created by Node#create_generic_subscription
  # (<tt>rclcpp::GenericSubscription</tt>).
  class GenericSubscription < Subscription
    # Takes a message as <tt>[serialized_message, message_info]</tt> or +nil+.
    def take
      take_serialized
    end
  end

  # Message borrowed from the middleware by Publisher#borrow_loaned_message
  # (<tt>rclcpp::LoanedMessage</tt>).
  class LoanedMessage
    def initialize(message_type, handle) # :nodoc:
      @handle = handle
      @message = handle ? message_type.new(**handle.to_h) : message_type.new
    end

    # The message to fill in (<tt>LoanedMessage::get</tt>).
    def get
      raise Error, 'loaned message is no longer valid' unless valid?

      @message
    end

    # <tt>LoanedMessage::is_valid</tt>.
    def valid?
      !@message.nil?
    end

    # Returns the message and gives the loan back (<tt>LoanedMessage::release</tt>).
    def release
      message = get
      @handle&.return_loan
      @handle = @message = nil
      message
    end

    private

    def publish_by(publisher)
      message = get
      @handle ? @handle.publish(message.to_h) : publisher.send(:native_publish, message.serialize)
      @handle = @message = nil
    end
  end

  # Native handle of a middleware loan (internal).
  class LoanedMessageHandle # :nodoc:
  end

  # Serializes messages of one type (<tt>rclcpp::Serialization</tt>).
  class Serialization
    # +message_type+ - Message class or type name.
    def initialize(message_type)
      @message_type = Message.resolve(message_type)
    end

    # Returns +message+ as an RbROS2::SerializedMessage.
    def serialize_message(message)
      SerializedMessage.new(@message_type.coerce(message).serialize)
    end

    # Returns the message stored in +serialized_message+ (or CDR String).
    def deserialize_message(serialized_message)
      @message_type.deserialize(serialized_message.to_s)
    end
  end
end
