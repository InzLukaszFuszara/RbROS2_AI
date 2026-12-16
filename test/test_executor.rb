# frozen_string_literal: true

require 'test_helper'

class TestExecutor < Minitest::Test
  SHORT = RbROS2::Duration.new(0, 10_000_000)
  LONG = RbROS2::Duration.new(5)

  def setup
    @node = RbROS2::Node.new(name)
  end

  def count_ticks(executor, group: nil)
    ticks = 0
    timer = @node.create_wall_timer(SHORT, group: group) do
      ticks += 1
      executor.cancel if ticks == 3
    end
    [timer, -> { ticks }]
  end

  def test_executor_types_spin
    [RbROS2::Executors::SingleThreadedExecutor.new, RbROS2::Executors::StaticSingleThreadedExecutor.new,
     RbROS2::Executors::EventsExecutor.new, RbROS2::Executors::MultiThreadedExecutor.new(nil, 2)].each do |executor|
      _timer, ticks = count_ticks(executor)
      executor.add_node(@node)
      executor.spin
      executor.remove_node(@node)

      assert_equal 3, ticks.call, executor.class.name
      refute_predicate executor, :spinning?
    end
  end

  def test_multi_threaded_options
    options = RbROS2::ExecutorOptions.new
    options.max_conditions = 5

    assert_equal 5, options.max_conditions
    assert_predicate options.context, :valid?
    assert_equal 3, RbROS2::Executors::MultiThreadedExecutor.new(options, 3, timeout: SHORT).number_of_threads
    assert_raises(RbROS2::Error) { RbROS2::Executors::SingleThreadedExecutor.new.send(:native_number_of_threads) }
  end

  def test_multi_threaded_callback_error_propagates
    executor = RbROS2::Executors::MultiThreadedExecutor.new(nil, 3)
    group = @node.create_callback_group(:reentrant)
    @node.create_wall_timer(SHORT, group: group) { raise ArgumentError, 'boom' }
    executor.add_node(@node)

    assert_raises(ArgumentError) { executor.spin }
  end

  # A Ruby callback waiting for another Ruby callback of the same process:
  # the service callback runs in another Ruby thread while the timer waits.
  def test_multi_threaded_callback_waits_for_ruby_service
    srv = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')
    executor = RbROS2::Executors::MultiThreadedExecutor.new(nil, 4)
    service_name = "#{name}_add"
    @node.create_service(srv, service_name, group: @node.create_callback_group(:mutually_exclusive)) do |rq, rs|
      rs.sum = rq.a + rq.b
    end
    client = @node.create_client(srv, service_name, group: @node.create_callback_group(:mutually_exclusive))
    results = []
    @node.create_wall_timer(SHORT, group: @node.create_callback_group(:mutually_exclusive)) do
      future = client.async_send_request(srv::Request.new(a: results.size, b: 10))
      results << (future.wait_for(LONG) == :ready ? future.get.sum : :timeout)
      executor.cancel if results.size == 3
    end
    executor.add_node(@node)
    executor.spin

    assert_equal [10, 11, 12], results
  end

  # Callbacks of a reentrant group run concurrently, each in its own thread.
  def test_multi_threaded_reentrant_callbacks_run_concurrently
    executor = RbROS2::Executors::MultiThreadedExecutor.new(nil, 4)
    group = @node.create_callback_group(:reentrant)
    mutex = Mutex.new
    active = 0
    max_active = 0
    calls = 0
    @node.create_wall_timer(SHORT, group: group) do
      mutex.synchronize { max_active = [max_active, active += 1].max }
      sleep 0.2
      mutex.synchronize do
        active -= 1
        executor.cancel if (calls += 1) >= 6
      end
    end
    executor.add_node(@node)
    executor.spin

    assert_operator max_active, :>=, 2
  end

  def test_spin_variants
    executor = RbROS2::Executors::SingleThreadedExecutor.new
    ticks = 0
    @node.create_wall_timer(SHORT) { ticks += 1 }
    executor.spin_node_once(@node, LONG) while ticks.zero?

    assert_equal 1, ticks
    executor.add_node(@node)
    executor.spin_once(LONG) while ticks < 2
    executor.spin_some
    executor.spin_all(SHORT)
    executor.spin_node_all(RbROS2::Node.new("#{name}_other"), SHORT)

    assert_operator ticks, :>=, 2
  end

  def test_spin_until_future_complete
    executor = RbROS2::Executors::SingleThreadedExecutor.new
    service = RbROS2::ServiceDefinition.load('rcl_interfaces/srv/ListParameters')
    @node.create_service(service, 'list') { |_req, res| res.result.names = ['ok'] }
    client = @node.create_client(service, 'list')
    client.wait_for_service(LONG)
    executor.add_node(@node)
    future = client.async_send_request(service::Request.new)

    assert_equal :success, executor.spin_until_future_complete(future, LONG)
    assert_equal ['ok'], future.get.result.names
  end

  def test_callback_groups
    group = @node.create_callback_group(:mutually_exclusive, automatically_add_to_executor_with_node: false)
    @node.create_wall_timer(SHORT, group: group) { nil }

    assert_equal :mutually_exclusive, group.type
    refute_predicate group, :automatically_add_to_executor_with_node?
    assert_predicate group, :can_be_taken_from?
    assert_equal 1, group.size
    groups = []
    @node.for_each_callback_group { |g| groups << g }

    assert_includes groups, group

    executor = RbROS2::Executors::SingleThreadedExecutor.new
    executor.add_callback_group(group, @node)

    assert_equal [group], executor.manually_added_callback_groups
    assert_includes executor.all_callback_groups, group
    assert_empty executor.automatically_added_callback_groups_from_nodes
    executor.remove_callback_group(group)

    assert_empty executor.all_callback_groups
  end

  def test_options_callback_group
    group = @node.create_callback_group(:reentrant)
    options = RbROS2::SubscriptionOptions.new

    assert_nil options.callback_group
    options.callback_group = group

    assert_equal group, options.callback_group
    publisher_options = RbROS2::PublisherOptions.new
    publisher_options.callback_group = group

    assert_equal group, publisher_options.callback_group
  end

  def test_sync_parameters_client_with_executor
    executor = RbROS2::Executors::SingleThreadedExecutor.new
    @node.declare_parameter('answer', 42)
    client = RbROS2::SyncParametersClient.new(@node, executor: executor)

    assert client.wait_for_service(LONG)
    assert_equal 42, client.get_parameter('answer')
  end
end
