# frozen_string_literal: true

# State of one scenario: its tutorial directory, the last foreground command
# and the background processes.
class TutorialWorld
  attr_reader :directory, :env, :background
  attr_accessor :last, :ros2_used

  def initialize(directory)
    @directory = directory
    @env = TutorialEnvironment.for_scenario
    @background = {}
  end

  # Seconds a ros2 command line query is repeated while it does not find
  # the node yet (discovery race, seen on GitHub runners).
  DISCOVERY_RETRY = 20

  # What the ros2 command line prints when it has not discovered a running
  # node (or component container) yet.
  NOT_DISCOVERED = ['Node not found', 'Unable to find container node', 'NodeNameNonExistentError'].freeze

  def run(command, timeout: TutorialEnvironment::TIMEOUT)
    note_ros2(command)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + DISCOVERY_RETRY
    loop do
      self.last = TutorialProcess.run(command, directory, env, timeout)
      break unless node_not_discovered?(command) && Process.clock_gettime(Process::CLOCK_MONOTONIC) < deadline

      sleep 1
    end
    last
  end

  def start(command)
    note_ros2(command)
    raise "#{command.inspect} already runs in the background" if background.key?(command)

    background[command] = TutorialProcess.new(command, directory, env)
  end

  def process(command)
    background.fetch(command) { raise "#{command.inspect} was not started in the background" }
  end

  def cleanup
    background.each_value(&:stop)
    TutorialProcess.run('ros2 daemon stop', directory, env, 20) if ros2_used
  end

  private

  def node_not_discovered?(command)
    command.start_with?('ros2 ') && !last.success? && NOT_DISCOVERED.any? { |text| last.output.include?(text) }
  end

  def note_ros2(command)
    self.ros2_used = true if command.include?('ros2 ')
  end
end
