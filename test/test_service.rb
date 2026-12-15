# frozen_string_literal: true

require 'test_helper'

class TestService < Minitest::Test
  LIST = RbROS2::ServiceDefinition.load('rcl_interfaces/srv/ListParameters')
  PERIOD = RbROS2::Duration.new(5)

  def setup
    @node = RbROS2::Node.new(name)
  end

  def test_definition
    assert_same LIST, RbROS2::ServiceDefinition.resolve('rcl_interfaces/srv/ListParameters')
    assert_equal 'rcl_interfaces/srv/ListParameters_Request', LIST::Request.type_name
    assert_equal 0, LIST::Request.new.depth
  end

  def test_call_with_future
    service = @node.create_service(LIST, 'list') { |req, res| res.result.names = req.prefixes.map(&:upcase) }
    client = @node.create_client('rcl_interfaces/srv/ListParameters', 'list')

    assert client.wait_for_service(PERIOD)
    future = client.async_send_request(LIST::Request.new(prefixes: %w[a b]))

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    assert_equal %w[A B], future.get.result.names
    assert_equal :ready, future.wait_for(PERIOD)
    assert_equal '/list', service.service_name
    assert_predicate client, :service_is_ready?
  end

  def test_deferred_response
    pending = []
    service = @node.create_service(LIST, 'list_later', defer_response: true) { |id, req| pending << [id, req] }
    client = @node.create_client(LIST, 'list_later')
    client.wait_for_service(PERIOD)
    future = client.async_send_request(LIST::Request.new(prefixes: ['p']))

    assert_equal :timeout, RbROS2.spin_until_future_complete(@node, future, RbROS2::Duration.new(0, 200_000_000))
    assert_equal 1, pending.size
    id, request = pending.first
    service.send_response(id, { result: { names: request.prefixes } })

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    assert_equal ['p'], future.get.result.names
  end

  def test_deferred_response_with_service_handle
    @node.create_service(LIST, 'list_handle', defer_response: true) do |service, id, req|
      service.send_response(id, { result: { names: [req.depth.to_s] } })
    end
    client = @node.create_client(LIST, 'list_handle')
    client.wait_for_service(PERIOD)
    future = client.async_send_request({ depth: 9 })

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    assert_equal ['9'], future.get.result.names
  end

  def test_callback_with_request_id
    ids = []
    @node.create_service(LIST, 'list_ids') { |id, _req, res| (ids << id) && res.result.prefixes = ['x'] }
    client = @node.create_client(LIST, 'list_ids')
    client.wait_for_service(PERIOD)
    responses = []
    client.async_send_request({ depth: 1 }) { |future| responses << future.get }
    RbROS2.spin_all(@node, RbROS2::Duration.new(0, 50_000_000)) while responses.empty?

    assert_equal ['x'], responses.first.result.prefixes
    assert_kind_of RbROS2::RequestId, ids.first
  end

  def test_pending_requests
    client = @node.create_client(LIST, 'nobody')
    first = client.async_send_request(LIST::Request.new)
    client.async_send_request(LIST::Request.new)
    pruned = []

    assert client.remove_pending_request(first.request_id)
    assert_equal 1, client.prune_requests_older_than(RbROS2::Clock.new.now, pruned)
    assert_equal 1, pruned.size
    assert_equal 0, client.prune_pending_requests
    assert_equal :timeout, client.async_send_request(LIST::Request.new).wait_for(RbROS2::Duration.new(0, 1_000))
  end

  def test_take_request_and_send_response
    service = @node.create_service(LIST, 'manual') { |_req, _res| flunk 'not spun' }
    client = @node.create_client(LIST, 'manual')
    client.wait_for_service(PERIOD)
    future = client.async_send_request(LIST::Request.new(depth: 3))
    request, id = poll { service.take_request }
    service.send_response(id, result: { names: [request.depth.to_s] })

    assert_equal :success, RbROS2.spin_until_future_complete(@node, future, PERIOD)
    assert_equal ['3'], future.get.result.names
  end

  def test_errors
    assert_raises(RbROS2::Error) { RbROS2::ServiceDefinition.load('no_pkg/srv/Missing') }
    assert_raises(ArgumentError) { @node.create_service(LIST, 'x') }
    assert_nil @node.create_client(LIST, 'empty').take_response
  end

  def test_future_get_interrupted
    future = @node.create_client(LIST, 'silent').async_send_request(LIST::Request.new)
    thread = Thread.new { future.get }
    sleep 0.1
    thread.kill

    assert thread.join(2)
  end

  private

  def poll
    50.times do
      result = yield
      return result if result

      sleep 0.05
    end

    flunk 'timeout'
  end
end
