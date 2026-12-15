# frozen_string_literal: true

module RbROS2
  # Publisher options (<tt>rclcpp::PublisherOptions</tt>).
  class PublisherOptions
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
    # :method: ignore_local_publications?
    # <tt>SubscriptionOptions::ignore_local_publications</tt>.

    ##
    # :method: ignore_local_publications=
    # Sets <tt>SubscriptionOptions::ignore_local_publications</tt>.
  end

  # Publisher created by Node#create_publisher (<tt>rclcpp::Publisher</tt>).
  #
  # Native methods: +topic_name+, +subscription_count+,
  # +intra_process_subscription_count+, +actual_qos+, +assert_liveliness+,
  # +gid+ (Array of bytes), +queue_size+, +durability_transient_local?+.
  class Publisher
    # Message class published by this publisher.
    attr_reader :message_type

    # Publishes +message+ (an instance of #message_type).
    def publish(message)
      raise TypeError, "expected #{message_type}, got #{message.class}" unless message.is_a?(message_type)

      native_publish(message.serialize)
    end

    # Waits until all published messages are acknowledged; +timeout+ is an
    # RbROS2::Duration or +nil+ (forever).
    def wait_for_all_acked(timeout = nil)
      native_wait_for_all_acked(timeout)
    end
  end

  # Subscription created by Node#create_subscription (<tt>rclcpp::Subscription</tt>).
  #
  # Native methods: +topic_name+, +actual_qos+, +publisher_count+.
  class Subscription
    # Message class received by this subscription.
    attr_reader :message_type
  end
end
