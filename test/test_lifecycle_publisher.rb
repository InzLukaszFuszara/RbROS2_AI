# frozen_string_literal: true

require 'test_helper'

class TestLifecyclePublisher < Minitest::Test
  STRING = RbROS2::Message.load('std_msgs/msg/String')

  def setup
    @name = "#{self.class.name.downcase}_#{name}"
    @node = RbROS2::Lifecycle::LifecycleNode.new(@name)
    @topic = "lc_publisher_#{@name}"
    @publisher = @node.create_publisher(STRING, @topic, 10)
    @received = []
    @listener = RbROS2::Node.new("#{@name}_listener")
    @subscription = @listener.create_subscription(STRING, @topic, 10) { |m| @received << m.data }
  end

  def test_is_a_publisher
    assert_kind_of RbROS2::Publisher, @publisher
    assert_equal "/#{@topic}", @publisher.topic_name
    assert_same STRING, @publisher.message_type
  end

  def test_publishes_only_when_activated
    @publisher.publish(STRING.new(data: 'dropped'))
    @publisher.on_activate

    assert_predicate @publisher, :activated?
    spin_until { @publisher.subscription_count.positive? }
    @publisher.publish(STRING.new(data: 'sent'))
    spin_until { @received.any? }
    @publisher.on_deactivate

    refute_predicate @publisher, :activated?
    assert_nil @publisher.publish(STRING.new(data: 'dropped'))
    assert_equal ['sent'], @received
  end

  def test_activated_with_node
    @node.configure
    @node.activate

    assert_predicate @publisher, :activated?
    spin_until { @publisher.subscription_count.positive? }
    @publisher.publish(STRING.new(data: 'active'))
    spin_until { @received.any? }

    assert_equal ['active'], @received
  end

  def test_loaned_message_not_published_when_inactive
    loaned = @publisher.borrow_loaned_message
    loaned.get.data = 'loaned'
    @publisher.publish(loaned)

    assert_predicate loaned, :valid?
  end

  private

  def spin_until(timeout = 5)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    until yield
      flunk 'timed out' if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      RbROS2.spin_some(@listener)
    end
  end
end
