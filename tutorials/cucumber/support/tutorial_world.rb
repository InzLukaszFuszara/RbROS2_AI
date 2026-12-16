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

  def run(command, timeout: TutorialEnvironment::TIMEOUT)
    note_ros2(command)
    self.last = TutorialProcess.run(command, directory, env, timeout)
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

  def note_ros2(command)
    self.ros2_used = true if command.include?('ros2 ')
  end
end
