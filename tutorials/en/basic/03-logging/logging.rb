# frozen_string_literal: true

require 'rbros2'

RbROS2.init([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('logging_demo')
logger = node.logger

logger.debug('Hidden: the default level is INFO')
logger.info('Information')
logger.warn('Warning')
logger.error('Error')

logger.level = :debug
logger.debug('Now DEBUG is visible')
puts "Effective level: #{logger.effective_level}"

motor = logger.get_child('motor')
motor.info("Child logger: #{motor.name}")

3.times { |i| logger.info_once("Only once (iteration #{i})") }
3.times { |i| logger.warn_skipfirst("Skipping the first (iteration #{i})") }

RbROS2.shutdown
