# frozen_string_literal: true

require 'rbros2'

# A relay for any topic: the type is given on the command line, and messages
# pass through in serialized form (CDR) without deserialization.
args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
input, output, type = args.values_at(1, 2, 3)
abort 'Usage: ruby topic_relay.rb INPUT OUTPUT TYPE' unless type

node = RbROS2::Node.new('topic_relay')
publisher = node.create_generic_publisher(output, type, 10)
relayed = 0
subscription = node.create_generic_subscription(input, type, 10) do |serialized|
  publisher.publish(serialized)
  relayed += 1
  node.logger.info("Relayed #{serialized.size} bytes (#{relayed})") if relayed <= 3
end

# When we know the type, we can look inside the message.
Message = RbROS2::Message.load(type)
peeked = false
peek = node.create_generic_subscription(input, type, 10) do |serialized|
  next if peeked

  peeked = true
  node.logger.info("Peek: #{Message.deserialize(serialized.to_s).inspect}")
end

node.logger.info("Relay #{subscription.topic_name} -> #{publisher.topic_name} (#{type}), #{peek.topic_name}")
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
