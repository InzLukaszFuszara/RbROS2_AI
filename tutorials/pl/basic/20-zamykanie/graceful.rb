# frozen_string_literal: true

require 'rbros2'

args = RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
limit = args[1]&.to_i
node = RbROS2::Node.new('graceful')

# Wywoływany przy zamykaniu kontekstu; blok jest zwracany jako uchwyt.
RbROS2.on_shutdown { puts 'Callback zamykania: kontekst zamknięty' }

ticks = 0
timer = node.create_wall_timer(RbROS2::Duration.new(0, 300_000_000)) do
  node.logger.info("Pracuję... (#{ticks += 1})")
  RbROS2.shutdown if limit && ticks >= limit
end

begin
  RbROS2.spin(node)
rescue Interrupt
  puts 'Otrzymano Ctrl-C'
ensure
  puts 'Sprzątam: anuluję timer'
  timer.cancel
  RbROS2.shutdown if RbROS2.ok?
end
puts "Koniec, ok? = #{RbROS2.ok?}"
