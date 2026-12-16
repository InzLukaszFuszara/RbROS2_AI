# frozen_string_literal: true

# Calls +add_two_ints+ once and prints the sum.
#
#   ruby examples/add_two_ints_client.rb A B [--ros-args ...]

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
a = Integer(args.fetch(1, 2))
b = Integer(args.fetch(2, 3))
AddTwoInts = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')

node = RbROS2::Node.new('add_two_ints_client')
client = node.create_client(AddTwoInts, 'add_two_ints')
until client.wait_for_service(RbROS2::Duration.new(1))
  abort 'Interrupted while waiting for the service.' unless RbROS2.ok?
  node.logger.info('Service not available, waiting again...')
end

# A request sent right after discovery can go unanswered: the server may not
# have discovered this client yet. Send it again after 5 s (3 attempts).
request = AddTwoInts::Request.new(a: a, b: b)
future = nil
answered = 3.times.any? do |attempt|
  node.logger.warn('No answer, sending the request again...') if attempt.positive?
  future = client.async_send_request(request)
  next true if RbROS2.spin_until_future_complete(node, future, RbROS2::Duration.new(5)) == :success

  client.prune_pending_requests
  false
end
if answered
  node.logger.info("Result of add_two_ints: #{future.get.sum}")
  status = true
else
  node.logger.error('Failed to call service add_two_ints')
  status = false
end
RbROS2.shutdown
exit(status)
