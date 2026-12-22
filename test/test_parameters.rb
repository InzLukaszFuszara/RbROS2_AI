# frozen_string_literal: true

require 'test_helper'
require 'tempfile'
require 'timeout'

class TestParameterValue < Minitest::Test
  def test_inferred_types
    [
      [nil, :not_set], [true, :bool], [3, :integer], [1.5, :double], ['a', :string],
      ['a'.b, :byte_array], [[true], :bool_array], [[1, 2], :integer_array],
      [[1, 2.5], :double_array], [%w[a b], :string_array]
    ].each do |value, type|
      parameter_value = RbROS2::ParameterValue.new(value)

      assert_equal type, parameter_value.type
      value.nil? ? assert_nil(parameter_value.get) : assert_equal(value, parameter_value.get)
    end
  end

  def test_explicit_type_and_messages
    value = RbROS2::ParameterValue.new([], :double_array)

    assert_equal :double_array, value.type
    assert_equal value, RbROS2::ParameterValue.from_value_msg(value.to_value_msg)
    assert_raises(ArgumentError) { RbROS2::ParameterValue.new([]) }
    assert_raises(TypeError) { RbROS2::ParameterValue.new([1, 'a']) }
  end
end

class TestParameter < Minitest::Test
  def test_accessors
    parameter = RbROS2::Parameter.new('speed', 2.5)

    assert_equal 'speed', parameter.name
    assert_equal :double, parameter.type
    assert_equal 'double', parameter.type_name
    assert_in_delta 2.5, parameter.as_double
    assert_equal '2.500000', parameter.value_to_string
    assert_raises(RbROS2::Error) { parameter.as_int }
  end

  def test_messages
    parameter = RbROS2::Parameter.new('names', %w[a b])

    assert_equal parameter, RbROS2::Parameter.from_parameter_msg(parameter.to_parameter_msg)
    assert_equal %w[a b], parameter.value_message.string_array_value
  end
end

class TestNodeParameters < Minitest::Test
  def setup
    @node = RbROS2::Node.new(name)
  end

  def test_declare_get_set
    assert_equal 5, @node.declare_parameter('count', 5, descriptor: { description: 'items' })
    assert_nil @node.declare_parameter('typed', :string)
    assert @node.parameter?('count')
    assert_predicate @node.set_parameter(RbROS2::Parameter.new('count', 7)), :successful
    assert_equal 7, @node.get_parameter('count').value
    assert_equal 'items', @node.describe_parameter('count').description
    assert_equal %i[integer not_set], @node.get_parameter_types(%w[count typed])
    assert_equal 1, @node.get_parameter_or('missing', 1)
  end

  def test_declare_parameters_and_prefix
    values = @node.declare_parameters('arm', { 'speed' => 1.0, 'name' => ['a', { read_only: true }] })

    assert_equal ['a', 1.0], values
    assert_equal({ 'name' => 'a', 'speed' => 1.0 }, @node.get_parameters('arm'))
    assert_equal %w[arm.name arm.speed], @node.list_parameters(['arm'], 0).names.sort
    refute_predicate @node.set_parameter(RbROS2::Parameter.new('arm.name', 'b')), :successful
  end

  def test_undeclare_dynamic_parameter
    @node.declare_parameter('dynamic', 1, descriptor: { dynamic_typing: true })
    @node.undeclare_parameter('dynamic')

    refute @node.parameter?('dynamic')
    assert_raises(RbROS2::Error) { @node.get_parameter('dynamic') }
  end

  def test_parameter_callbacks
    @node.declare_parameter('limit', 1)
    seen = []
    pre = @node.add_pre_set_parameters_callback { |ps| ps << RbROS2::Parameter.new('limit', 2) if ps.empty? }
    on = @node.add_on_set_parameters_callback { |ps| { successful: ps.all? { |p| p.value < 10 } } }
    post = @node.add_post_set_parameters_callback { |ps| seen.concat(ps.map(&:value)) }

    assert_predicate @node.set_parameters_atomically([RbROS2::Parameter.new('limit', 3)]), :successful
    refute_predicate @node.set_parameter(RbROS2::Parameter.new('limit', 11)), :successful
    assert_equal [3], seen
    [pre, on, post].zip(%i[pre on post]).each { |h, k| @node.send(:"remove_#{k}_set_parameters_callback", h) }
  end

  def test_node_options_overrides
    options = RbROS2::NodeOptions.new
    options.append_parameter_override('rate', 10)

    assert_equal ['rate'], options.parameter_overrides.map(&:name)
    node = RbROS2::Node.new("#{name}_o", options: options)

    assert_equal 10, node.declare_parameter('rate', 1)
    assert_kind_of RbROS2::PublisherOptions, options.parameter_event_publisher_options
  end

  def test_node_options_overrides_from_hash
    options = RbROS2::NodeOptions.new
    options.parameter_overrides = { 'rate' => 10, 'name' => 'arm' }

    assert_equal({ 'rate' => 10, 'name' => 'arm' }, options.parameter_overrides.to_h { |p| [p.name, p.value] })
    options.parameter_overrides = [RbROS2::Parameter.new('rate', 20)]

    assert_equal [20], options.parameter_overrides.map(&:value)
    assert_raises(TypeError) { options.parameter_overrides = { rate: 10 } }
    assert_raises(TypeError) { options.append_parameter_override(:rate, 10) }
  end
end

class TestParameterClients < Minitest::Test
  TIMEOUT = RbROS2::Duration.new(5)

  def setup
    @server = RbROS2::Node.new("#{name}_server")
    @server.declare_parameter('gain', 2.0)
    @client_node = RbROS2::Node.new("#{name}_client")
  end

  def test_async_client
    client = RbROS2::AsyncParametersClient.new(@client_node, @server.fully_qualified_name)

    assert client.wait_for_service(TIMEOUT)
    future = client.set_parameters([RbROS2::Parameter.new('gain', 3.0)])
    spin_both(future)

    assert_predicate future.get.first, :successful
    future = client.get_parameters(['gain'])
    spin_both(future)

    assert_in_delta 3.0, future.get.first.value
    future = client.list_parameters([], 0)
    spin_both(future)

    assert_includes future.get.names, 'gain'
  end

  def test_sync_client_on_own_node
    client = RbROS2::SyncParametersClient.new(@server)

    assert client.wait_for_service(TIMEOUT)
    assert_in_delta 2.0, client.get_parameter('gain')
    assert_equal 9, client.get_parameter('unknown', 9)
    assert_equal [:double], client.get_parameter_types(['gain'], TIMEOUT)
    assert_predicate client.set_parameters_atomically([RbROS2::Parameter.new('gain', 4.0)], TIMEOUT), :successful
  end

  # A call without a time limit waits for the response forever; a Ruby
  # interrupt (here Timeout) stops it.
  def test_sync_client_call_is_interruptible
    client = RbROS2::SyncParametersClient.new(@client_node, "no_such_node_#{Process.pid}")
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    assert_raises(Timeout::Error) { Timeout.timeout(0.5) { client.get_parameter('gain') } }
    assert_raises(Timeout::Error) { Timeout.timeout(0.5) { client.get_parameters(['gain']) } }
    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 5
  end

  def test_yaml_parameter_map
    Tempfile.create(%w[params .yaml]) do |file|
      file.write("/node:\n  ros__parameters:\n    gain: 5.0\n")
      file.flush
      map = RbROS2.parameter_map_from_yaml_file(file.path)

      assert_equal ['gain'], RbROS2.parameters_from_map(map, '/node').map(&:name)
    end
  end

  private

  def spin_both(future)
    50.times do
      [@server, @client_node].each { |node| RbROS2.spin_some(node) }
      return if future.wait_for(RbROS2::Duration.new(0, 20_000_000)) == :ready
    end

    flunk 'timeout'
  end
end

class TestParameterEvents < Minitest::Test
  def setup
    @node = RbROS2::Node.new(name)
  end

  def test_event_handler_and_filter
    handler = RbROS2::ParameterEventHandler.new(@node)
    changes = []
    events = []
    handle = handler.add_parameter_callback('mode') { |parameter| changes << parameter.value }
    event_handle = handler.add_parameter_event_callback { |event| events << event }
    @node.declare_parameter('mode', 'idle')
    @node.set_parameter(RbROS2::Parameter.new('mode', 'run'))
    20.times { RbROS2.spin_some(@node) || sleep(0.02) } until changes.include?('run') || events.size > 5

    assert_includes changes, 'run'
    assert_equal 'mode', handle.parameter_name
    event = events.find { |e| e.changed_parameters.any? }

    assert_equal 'run',
                 RbROS2::ParameterEventHandler.get_parameter_from_event(event, 'mode', @node.fully_qualified_name).value
    assert_equal [:changed], RbROS2::ParameterEventsFilter.new(event, ['mode'], %i[changed]).events.map(&:first)
    handler.remove_parameter_callback(handle)
    handler.remove_parameter_event_callback(event_handle)
  end

  def test_parameter_service_and_event_subscription
    options = RbROS2::NodeOptions.new
    options.start_parameter_services = false
    node = RbROS2::Node.new("#{name}_bare", options: options)

    assert_kind_of RbROS2::ParameterService, RbROS2::ParameterService.new(node)
    subscription = RbROS2::AsyncParametersClient.on_parameter_event(node) { nil }

    assert_equal '/parameter_events', subscription.topic_name
  end
end
