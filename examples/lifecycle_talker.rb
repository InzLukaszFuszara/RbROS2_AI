# frozen_string_literal: true

# Managed talker (rclcpp demo "lifecycle_talker"): a lifecycle node
# publishing "Lifecycle HelloWorld #N" on +lifecycle_chatter+ every second,
# but only while active. Drive it with the lifecycle services, e.g.
#
#   ruby examples/lifecycle_talker.rb [--ros-args ...]
#   ros2 lifecycle set /lc_talker configure
#   ros2 lifecycle set /lc_talker activate

require 'rbros2'

RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

# Publisher and timer created on configure, destroyed on cleanup.
class LifecycleTalker < RbROS2::Lifecycle::LifecycleNode
  def initialize
    super('lc_talker')
    @count = 0
  end

  def on_configure(_previous_state)
    @publisher = create_publisher(StringMsg, 'lifecycle_chatter', 10)
    @timer = create_wall_timer(RbROS2::Duration.new(1)) { publish }
    logger.info('on_configure() is called.')
    :success
  end

  def on_activate(previous_state)
    super
    logger.info('on_activate() is called.')
    :success
  end

  def on_deactivate(previous_state)
    super
    logger.info('on_deactivate() is called.')
    :success
  end

  def on_cleanup(_previous_state)
    @timer.cancel
    @timer = @publisher = nil
    logger.info('on_cleanup() is called.')
    :success
  end

  def on_shutdown(previous_state)
    @timer&.cancel
    @timer = @publisher = nil
    logger.info("on_shutdown() is called from state #{previous_state.label}.")
    :success
  end

  private

  def publish
    message = StringMsg.new(data: "Lifecycle HelloWorld ##{@count += 1}")
    if @publisher.activated?
      logger.info("Lifecycle publisher is active. Publishing: [#{message.data}]")
    else
      logger.info('Lifecycle publisher is currently inactive. Messages are not published.')
    end
    @publisher.publish(message)
  end
end

node = LifecycleTalker.new
node.logger.info("Ready: #{node.current_state.label}")

begin
  RbROS2.spin(node)
rescue Interrupt
  # Ctrl-C: rclcpp's signal handler has already shut the context down.
ensure
  RbROS2.shutdown if RbROS2.ok?
end
