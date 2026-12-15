# frozen_string_literal: true

require 'test_helper'

class TestTopics < Minitest::Test
  STRING = RbROS2::Message.load('std_msgs/msg/String')

  def setup
    @node = RbROS2::Node.new(name)
  end

  def test_publish_and_receive
    received = []
    sub = @node.create_subscription(STRING, 'chatter', 10) { |msg| received << msg.data }
    pub = @node.create_publisher('std_msgs/msg/String', 'chatter', RbROS2::QoS.new(10))
    spin_until { pub.publish(STRING.new(data: 'hi')) || received.any? }

    assert_equal 'hi', received.first
    assert_equal '/chatter', sub.topic_name
    assert_equal 1, pub.subscription_count
    assert_equal 1, sub.publisher_count
  end

  def test_callback_survives_garbage_collection
    received = []
    sub = @node.create_subscription(STRING, 'gc_chatter', 10) { |msg| received << msg.data }
    pub = @node.create_publisher(STRING, 'gc_chatter', 10)
    3.times { GC.start(full_mark: true, immediate_sweep: true) }
    20.times do
      pub.publish(STRING.new(data: 'kept'))
      stressed { RbROS2.spin_some(@node) }
      break if received.any?
    end

    assert_equal 'kept', received.first
    assert_equal '/gc_chatter', sub.topic_name
  end

  def test_publisher_info
    pub = @node.create_publisher(STRING, 'info', RbROS2::QoS.new(4).transient_local)

    assert_equal STRING, pub.message_type
    assert_equal 4, pub.queue_size
    assert_predicate pub, :durability_transient_local?
    assert_equal :transient_local, pub.actual_qos.durability
    assert_equal 16, pub.gid.size
    assert pub.wait_for_all_acked(RbROS2::Duration.new(1))
    assert_raises(TypeError) { pub.publish('text') }
  end

  def test_options
    pub_options = RbROS2::PublisherOptions.new
    pub_options.use_intra_process_comm = :disable
    sub_options = RbROS2::SubscriptionOptions.new
    sub_options.ignore_local_publications = true

    assert_equal :disable, pub_options.use_intra_process_comm
    assert_kind_of RbROS2::Publisher, @node.create_publisher(STRING, 'opt', 1, options: pub_options)
    assert_kind_of RbROS2::Subscription, @node.create_subscription(STRING, 'opt', 1, options: sub_options) { nil }
  end

  def test_callback_exception_propagates
    @node.create_subscription(STRING, 'boom', 10) { raise KeyError, 'callback' }
    pub = @node.create_publisher(STRING, 'boom', 10)

    assert_raises(KeyError) { spin_until { pub.publish(STRING.new) || false } }
  end

  private

  def spin_until(timeout: 5)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    until yield
      RbROS2.spin_some(@node)
      sleep 0.01
      flunk 'timeout' if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
    end
  end

  # Runs the block with a garbage collection on every allocation.
  def stressed
    GC.stress = true
    yield
  ensure
    GC.stress = false
  end
end
