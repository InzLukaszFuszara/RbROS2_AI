# frozen_string_literal: true

# Cucumber environment for the tutorials (tutorials/*/NN-*/tutorial.feature).
#
# Each scenario runs in the directory of its tutorial, exactly as a reader
# would: commands are executed by bash, Ruby scripts load the gem from this
# repository (lib/) unless RBROS2_TUTORIALS_INSTALLED_GEM=1 is set, and every
# scenario gets its own ROS_DOMAIN_ID so that scenarios do not see each other.

require 'English'
require 'rbconfig'
require 'timeout'
require_relative 'tutorial_process'
require_relative 'tutorial_world'

# Settings shared by all scenarios (overridable by environment variables).
module TutorialEnvironment
  ROOT = File.expand_path('../../..', __dir__)
  TIMEOUT = Float(ENV.fetch('TUTORIAL_TIMEOUT', 60))
  FIRST_DOMAIN_ID = Integer(ENV.fetch('TUTORIAL_FIRST_DOMAIN_ID', 1))
  DOMAIN_IDS = 100
  # Git Bash would turn arguments such as /chatter into Windows paths.
  # UTF-8 locale and Python I/O so Polish text survives command lines and pipes.
  GIT_BASH = { 'MSYS_NO_PATHCONV' => '1', 'MSYS2_ARG_CONV_EXCL' => '*', 'LANG' => 'C.UTF-8',
               'LC_ALL' => 'C.UTF-8', 'PYTHONUTF8' => '1', 'PYTHONIOENCODING' => 'utf-8',
               'BASH_ENV' => File.join(__dir__, 'windows_bash_env.sh') }.freeze

  @scenarios = 0

  class << self
    # Environment of the processes started in one scenario.
    def for_scenario
      @scenarios += 1
      env = {
        'ROS_DOMAIN_ID' => (((FIRST_DOMAIN_ID + Process.pid + @scenarios) % DOMAIN_IDS) + 1).to_s,
        'ROS_AUTOMATIC_DISCOVERY_RANGE' => 'LOCALHOST',
        'RCUTILS_COLORIZED_OUTPUT' => '0',
        'RCUTILS_LOGGING_BUFFERED_STREAM' => '0',
        'PYTHONUNBUFFERED' => '1'
      }
      env['RUBYLIB'] = rubylib unless installed_gem?
      Gem.win_platform? ? env.merge(GIT_BASH) : env
    end

    def rubylib = [File.join(ROOT, 'lib'), ENV.fetch('RUBYLIB', nil)].compact.join(File::PATH_SEPARATOR)

    def installed_gem?
      ENV['RBROS2_TUTORIALS_INSTALLED_GEM'] == '1'
    end
  end
end

Before do |scenario|
  abort 'Source ROS 2 Jazzy first: source /opt/ros/jazzy/setup.bash' unless ENV['ROS_DISTRO'] == 'jazzy'
  @tutorial = TutorialWorld.new(File.dirname(File.expand_path(scenario.location.file)))
end

After do |scenario|
  if scenario.failed?
    @tutorial.background.each do |command, process|
      log("--- #{command} (background) ---\n#{process.output}")
    end
  end
  @tutorial.cleanup
end
