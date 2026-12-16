# frozen_string_literal: true

require 'rbros2'

RbROS2.init
StringMsg = RbROS2::Message.load('std_msgs/msg/String')
node = RbROS2::Node.new('wait_set_loop')

# Blok subskrypcji nie będzie wołany: wiadomości odbieramy sami przez #take.
subscription = node.create_subscription(StringMsg, 'commands', 10) { nil }
alarm = RbROS2::GuardCondition.new
wait_set = RbROS2::WaitSet.new(subscriptions: [subscription], guard_conditions: [alarm])

# Inny wątek Ruby zgłasza alarm po 2 sekundach.
Thread.new do
  sleep 2
  alarm.trigger
end

commands = []
alarm_seen = false
node.logger.info('Czekam na zdarzenia')
until alarm_seen && commands.size >= 2
  result = wait_set.wait(RbROS2::Duration.new(1))
  case result.kind
  when :timeout
    node.logger.info('Cisza (timeout)')
  when :ready
    if result.next_ready_subscription
      message, info = subscription.take
      commands << message.data
      node.logger.info("Polecenie: #{message.data} (seq #{info.reception_sequence_number})")
    else
      alarm_seen = true
      node.logger.warn('Alarm z innego wątku!')
    end
  end
end
puts "Odebrane polecenia: #{commands.uniq.join(', ')}"
RbROS2.shutdown
