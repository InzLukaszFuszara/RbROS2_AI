# frozen_string_literal: true

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

# A managed node: creates its resources on configure, publishes only while active.
class ManagedCamera < RbROS2::Lifecycle::LifecycleNode
  def initialize
    super('camera')
    @frame = 0
  end

  def on_configure(_previous_state)
    @publisher = create_publisher(StringMsg, 'frames', 10)
    @timer = create_wall_timer(RbROS2::Duration.new(0, 300_000_000)) { capture }
    logger.info('Camera configured')
    :success
  end

  def on_activate(previous_state)
    super # activates the LifecyclePublisher
    logger.info('Camera active')
    :success
  end

  def on_deactivate(previous_state)
    super
    logger.info('Camera paused')
    :success
  end

  def on_cleanup(_previous_state)
    @timer.cancel
    @timer = @publisher = nil
    logger.info('Resources released')
    :success
  end

  def on_shutdown(_previous_state)
    @timer&.cancel
    logger.info('Camera off')
    :success
  end

  private

  def capture
    return unless @publisher.activated?

    @publisher.publish(StringMsg.new(data: "frame #{@frame += 1}"))
  end
end

node = ManagedCamera.new
node.logger.info("Initial state: #{node.current_state.label}")
begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C ends the program.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
