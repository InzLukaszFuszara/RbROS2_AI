# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('wait_set_loop')

# The subscription block is never called: we take messages ourselves with #take.
subscription = node.create_subscription(StringMsg, 'commands', 10) { nil }
alarm = RbROS2::GuardCondition.new
wait_set = RbROS2::WaitSet.new(subscriptions: [subscription], guard_conditions: [alarm])

# Another Ruby thread raises the alarm after 2 seconds.
Thread.new do
  sleep 2
  alarm.trigger
end

commands = []
alarm_seen = false
node.logger.info('Waiting for events')
until alarm_seen && commands.size >= 2
  result = wait_set.wait(RbROS2::Duration.new(1))
  case result.kind
  when :timeout
    node.logger.info('Quiet (timeout)')
  when :ready
    if result.next_ready_subscription
      message, info = subscription.take
      commands << message.data
      node.logger.info("Command: #{message.data} (seq #{info.reception_sequence_number})")
    else
      alarm_seen = true
      node.logger.warn('Alarm from another thread!')
    end
  end
end
puts "Received commands: #{commands.uniq.join(', ')}"
RbROS2.shutdown
