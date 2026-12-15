# frozen_string_literal: true

require_relative 'rbros2/version'
require 'rbros2/rbros2'
require_relative 'rbros2/exceptions'
require_relative 'rbros2/utilities'
require_relative 'rbros2/context'
require_relative 'rbros2/node'
require_relative 'rbros2/logger'
require_relative 'rbros2/time'
require_relative 'rbros2/message'
require_relative 'rbros2/qos'
require_relative 'rbros2/topics'
require_relative 'rbros2/timer'
require_relative 'rbros2/service'
require_relative 'rbros2/parameters'
require_relative 'rbros2/node_parameters'
require_relative 'rbros2/node_interfaces'
require_relative 'rbros2/executor'
require_relative 'rbros2/graph'
require_relative 'rbros2/lowlevel'
require_relative 'rbros2/action'
require_relative 'rbros2/lifecycle'
require_relative 'rbros2/components'

# Ruby bindings for the ROS 2 C++ client library +rclcpp+.
#
# Every method maps to an +rclcpp+ function; see ROADMAP.md for the table.
#
#   RbROS2.init
#   node = RbROS2::Node.new('talker')
#   node.logger.info('Hello')
#   RbROS2.shutdown
module RbROS2
  ##
  # :singleton-method: remove_ros_arguments
  # :call-seq: remove_ros_arguments(argv) -> Array<String>
  #
  # Returns +argv+ without ROS-specific arguments
  # (<tt>rclcpp::remove_ros_arguments</tt>). +argv+ includes the program name.

  ##
  # :singleton-method: uninstall_signal_handlers
  # :call-seq: uninstall_signal_handlers -> true or false
  #
  # Uninstalls the rclcpp signal handlers (<tt>rclcpp::uninstall_signal_handlers</tt>).

  ##
  # :singleton-method: signal_handlers_installed?
  # :call-seq: signal_handlers_installed? -> true or false
  #
  # <tt>rclcpp::signal_handlers_installed</tt>.

  ##
  # :singleton-method: current_signal_handler_options
  # :call-seq: current_signal_handler_options -> :all, :sigint, :sigterm or :none
  #
  # <tt>rclcpp::get_current_signal_handler_options</tt>.

  ##
  # :singleton-method: get_logger
  # :call-seq: get_logger(name) -> RbROS2::Logger
  #
  # Returns a named logger (<tt>rclcpp::get_logger</tt>).

  ##
  # :singleton-method: logging_directory
  # :call-seq: logging_directory -> String
  #
  # Directory used for ROS log files (<tt>rclcpp::get_logging_directory</tt>).

  ##
  # :singleton-method: spin
  # :call-seq: spin(node) -> nil
  #
  # Executes callbacks of +node+ until shutdown (<tt>rclcpp::spin</tt>).
  # Ruby exceptions raised in callbacks stop spinning and propagate.

  ##
  # :singleton-method: spin_some
  # :call-seq: spin_some(node) -> nil
  #
  # Executes ready callbacks of +node+ (<tt>rclcpp::spin_some</tt>).

  ##
  # :singleton-method: spin_all
  # :call-seq: spin_all(node, max_duration) -> nil
  #
  # Executes callbacks until none are ready or +max_duration+ passes
  # (<tt>rclcpp::spin_all</tt>).
end
