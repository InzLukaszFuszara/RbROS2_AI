# frozen_string_literal: true

require 'test_helper'

class TestLowLevel < Minitest::Test
  STRING = 'std_msgs/msg/String'
  LIST = 'rcl_interfaces/srv/ListParameters'
  SHORT = RbROS2::Duration.new(0, 10_000_000)
  LONG = RbROS2::Duration.new(5)

  def setup
    @node = RbROS2::Node.new(name)
  end

  def eventually(seconds = 5)
    deadline = Time.now + seconds
    sleep 0.01 until yield || Time.now > deadline

    assert yield
  end

  def test_wait_set_subscription_and_take
    sub = @node.create_subscription(STRING, 'ws', 10) { nil }
    pub = @node.create_publisher(STRING, 'ws', 10)
    wait_set = RbROS2::WaitSet.new(subscriptions: [sub])
    pub.publish(sub.message_type.new(data: 'hi'))
    result = wait_set.wait(LONG)

    assert_equal :ready, result.kind
    assert_same wait_set, result.wait_set
    assert_same sub, result.next_ready_subscription
    message, info = sub.take

    assert_equal 'hi', message.data
    assert_kind_of RbROS2::MessageInfo, info
    assert_operator info.source_timestamp, :>, 0
    assert_equal pub.gid.take(16), info.publisher_gid.take(16)
    assert_nil sub.take
    assert_predicate sub, :serialized?
  end

  def test_wait_set_timeout_guard_condition_and_invalid_result
    guard = RbROS2::GuardCondition.new
    wait_set = RbROS2::ThreadSafeWaitSet.new(guard_conditions: [guard])

    assert_equal :timeout, wait_set.wait(SHORT).kind
    guard.trigger
    first = wait_set.wait(LONG)

    assert_equal :ready, first.kind
    wait_set.remove_guard_condition(guard)

    assert_equal :invalid, first.kind
    assert_equal :empty, RbROS2::WaitSet.new.wait(SHORT, &:kind)
  end

  def test_wait_set_timer_and_manual_call
    ticks = 0
    timer = @node.create_wall_timer(SHORT) { ticks += 1 }
    wait_set = RbROS2::WaitSet.new(timers: [timer])
    result = wait_set.wait(LONG)
    ready, index = result.peek_next_ready_timer

    assert_same timer, ready
    result.clear_timer_with_index(index)

    assert_nil result.peek_next_ready_timer.first
    data = timer.call

    assert_kind_of RbROS2::TimerCallData, data
    timer.execute_callback(data)

    assert_equal 1, ticks
  end

  def test_wait_set_service_and_client
    service = @node.create_service(LIST, 'ws_list') { |_req, res| res.result.names = ['x'] }
    client = @node.create_client(LIST, 'ws_list')
    client.wait_for_service(LONG)
    wait_set = RbROS2::WaitSet.new(services: [service], clients: [client])
    client.async_send_request({})

    assert_same service, wait_set.wait(LONG).next_ready_service
    request, id = service.take_request
    service.send_response(id, { result: { names: [request.depth.to_s] } })
    wait_set.remove_service(service)

    assert_same client, wait_set.wait(LONG).next_ready_client
    response, = client.take_response

    assert_equal ['0'], response.result.names
  end

  class CountingWaitable < RbROS2::Waitable
    attr_reader :executed

    def take_data = :data

    def execute(data)
      (@executed ||= []) << data
    end
  end

  def test_waitable_with_wait_set
    waitable = CountingWaitable.new
    wait_set = RbROS2::WaitSet.new(waitables: [waitable])
    waitable.trigger
    result = wait_set.wait(LONG)

    assert_same waitable, result.next_ready_waitable
    assert_equal 1, waitable.number_of_ready_guard_conditions
    assert_raises(NotImplementedError) { RbROS2::Waitable.new.execute(nil) }
  end

  def test_guard_condition_on_trigger
    counts = []
    guard = RbROS2::GuardCondition.new
    guard.on_trigger { |count| counts << count }
    guard.trigger
    eventually { counts.sum == 1 }
    guard.on_trigger
  end

  def test_serialized_message_and_serialization
    serialization = RbROS2::Serialization.new(STRING)
    serialized = serialization.serialize_message({ data: 'abc' })

    assert_kind_of RbROS2::SerializedMessage, serialized
    assert_equal serialized.to_s.bytesize, serialized.size
    assert_equal 'abc', serialization.deserialize_message(serialized).data
    empty = RbROS2::SerializedMessage.new(64)

    assert_equal 0, empty.size
    assert_operator empty.capacity, :>=, 64
    empty.reserve(128)

    assert_operator empty.capacity, :>=, 128
    bytes = serialized.release

    assert_equal 'abc', serialization.deserialize_message(bytes).data
    assert_equal 0, serialized.size
  end

  def test_generic_publisher_and_subscription
    received = []
    infos = []
    @node.create_generic_subscription('generic', STRING, 10) do |message, info|
      received << message
      infos << info
    end
    typed = []
    @node.create_subscription(STRING, 'generic', 10) { |message| typed << message.data }
    publisher = @node.create_generic_publisher('generic', STRING, 10)

    assert_kind_of RbROS2::GenericPublisher, publisher
    publisher.publish(RbROS2::Serialization.new(STRING).serialize_message({ data: 'g' }))
    publisher.publish('l'.then { |d| RbROS2::Serialization.new(STRING).serialize_message({ data: d }).to_s })
    RbROS2.spin_some(@node) until typed.size == 2

    assert_equal %w[g l], typed
    # Loans are unsupported by the default middleware, so rclcpp raises.
    refute_predicate publisher, :can_loan_messages?
    assert_raises(RbROS2::Error) { publisher.publish_as_loaned_msg(RbROS2::SerializedMessage.new) }
    RbROS2.spin_some(@node) until received.size == 2

    assert_kind_of RbROS2::SerializedMessage, received.first
    assert_kind_of RbROS2::MessageInfo, infos.first
  end

  def test_loaned_message_fallback
    publisher = @node.create_publisher(STRING, 'loaned', 10)
    received = []
    @node.create_subscription(STRING, 'loaned', 10) { |message| received << message.data }

    refute_predicate publisher, :can_loan_messages?
    loaned = publisher.borrow_loaned_message

    assert_predicate loaned, :valid?
    loaned.get.data = 'loan'
    publisher.publish(loaned)

    refute_predicate loaned, :valid?
    RbROS2.spin_some(@node) while received.empty?

    assert_equal ['loan'], received
    other = publisher.borrow_loaned_message

    assert_kind_of RbROS2::Message, other.release
    assert_raises(RbROS2::Error) { other.get }
  end

  def test_event_callbacks_and_on_new_callbacks
    matched = []
    options = RbROS2::PublisherOptions.new
    on_matched = ->(status) { matched << status }
    options.event_callbacks = { matched: on_matched }

    assert_equal({ matched: on_matched }, options.event_callbacks)
    publisher = @node.create_publisher(STRING, 'events', 10, options: options)
    new_events = []
    publisher.on_new_qos_event(:matched) { |count| new_events << count }
    new_messages = []
    sub = @node.create_subscription(STRING, 'events', 10) { nil }
    sub.on_new_message { |count| new_messages << count }
    RbROS2.spin_some(@node) while matched.empty?

    assert_equal 1, matched.first[:current_count]
    publisher.publish(sub.message_type.new(data: 'x'))
    eventually { new_messages.sum >= 1 }
    sub.clear_on_new_message_callback
    sub.on_new_qos_event(:message_lost) { nil }
    sub.clear_on_new_qos_event_callback(:message_lost)
    publisher.clear_on_new_qos_event_callback(:matched)
    assert_raises(ArgumentError) { publisher.on_new_qos_event(:message_lost) { nil } }
    sub_options = RbROS2::SubscriptionOptions.new
    sub_options.event_callbacks = { message_lost: ->(_) {} }

    assert_equal [:message_lost], sub_options.event_callbacks.keys
  end

  def test_generic_client_and_on_new_request
    requests = []
    service = @node.create_service(LIST, 'generic_list') { |req, res| res.result.names = req.prefixes }
    service.on_new_request { |count| requests << count }
    client = @node.create_generic_client('generic_list', LIST)
    responses = []
    client.on_new_response { |count| responses << count }

    assert client.wait_for_service(LONG)
    assert_predicate client, :service_is_ready?
    future = client.async_send_request({ prefixes: ['p'] })

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, LONG)
    assert_equal ['p'], future.get.result.names
    eventually { requests.sum >= 1 && responses.sum >= 1 }

    assert_equal '/generic_list', client.service_name
    assert_equal 0, client.prune_pending_requests
    service.clear_on_new_request_callback
    client.clear_on_new_response_callback
  end

  def test_memory_strategy
    options = RbROS2::ExecutorOptions.new
    strategy = RbROS2::MemoryStrategies.create_default_strategy
    options.memory_strategy = strategy

    assert_kind_of RbROS2::MemoryStrategy, options.memory_strategy
    RbROS2::Executors::SingleThreadedExecutor.new(options).spin_some
  end
end
