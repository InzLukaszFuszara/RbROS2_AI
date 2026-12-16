# frozen_string_literal: true

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

# Węzeł zarządzany: zasoby tworzy przy konfiguracji, publikuje tylko gdy aktywny.
class ManagedCamera < RbROS2::Lifecycle::LifecycleNode
  def initialize
    super('camera')
    @frame = 0
  end

  def on_configure(_previous_state)
    @publisher = create_publisher(StringMsg, 'frames', 10)
    @timer = create_wall_timer(RbROS2::Duration.new(0, 300_000_000)) { capture }
    logger.info('Skonfigurowano kamerę')
    :success
  end

  def on_activate(previous_state)
    super # aktywuje LifecyclePublisher
    logger.info('Kamera aktywna')
    :success
  end

  def on_deactivate(previous_state)
    super
    logger.info('Kamera wstrzymana')
    :success
  end

  def on_cleanup(_previous_state)
    @timer.cancel
    @timer = @publisher = nil
    logger.info('Zasoby zwolnione')
    :success
  end

  def on_shutdown(_previous_state)
    @timer&.cancel
    logger.info('Kamera wyłączona')
    :success
  end

  private

  def capture
    return unless @publisher.activated?

    @publisher.publish(StringMsg.new(data: "klatka #{@frame += 1}"))
  end
end

node = ManagedCamera.new
node.logger.info("Stan początkowy: #{node.current_state.label}")
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C kończy program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
