# frozen_string_literal: true

require 'rbros2'

RbROS2.init([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('logging_demo')
logger = node.logger

logger.debug('Niewidoczny: domyślny poziom to INFO')
logger.info('Informacja')
logger.warn('Ostrzeżenie')
logger.error('Błąd')

logger.level = :debug
logger.debug('Teraz DEBUG jest widoczny')
puts "Poziom efektywny: #{logger.effective_level}"

motor = logger.get_child('motor')
motor.info("Logger potomny: #{motor.name}")

3.times { |i| logger.info_once("Tylko raz (iteracja #{i})") }
3.times { |i| logger.warn_skipfirst("Pomijam pierwszy (iteracja #{i})") }

RbROS2.shutdown
