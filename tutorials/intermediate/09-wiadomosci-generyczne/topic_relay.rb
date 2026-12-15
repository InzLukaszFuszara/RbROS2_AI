# frozen_string_literal: true

require 'rbros2'

# Przekaźnik dowolnego tematu: typ podany w wierszu poleceń, wiadomości
# przechodzą w postaci zserializowanej (CDR) bez deserializacji.
args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
input, output, type = args.values_at(1, 2, 3)
abort 'Użycie: ruby topic_relay.rb WEJŚCIE WYJŚCIE TYP' unless type

node = RbROS2::Node.new('topic_relay')
publisher = node.create_generic_publisher(output, type, 10)
relayed = 0
subscription = node.create_generic_subscription(input, type, 10) do |serialized|
  publisher.publish(serialized)
  relayed += 1
  node.logger.info("Przekazano #{serialized.size} bajtów (#{relayed})") if relayed <= 3
end

# Gdy znamy typ, możemy zajrzeć do środka wiadomości.
Message = RbROS2::Message.load(type)
peeked = false
peek = node.create_generic_subscription(input, type, 10) do |serialized|
  next if peeked

  peeked = true
  node.logger.info("Podgląd: #{Message.deserialize(serialized.to_s).inspect}")
end

node.logger.info("Przekaźnik #{subscription.topic_name} -> #{publisher.topic_name} (#{type}), #{peek.topic_name}")
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C kończy program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
