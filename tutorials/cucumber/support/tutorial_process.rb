# frozen_string_literal: true

require 'open3'

# A command typed by the tutorial reader, run by bash in its own process
# group (Ctrl-C reaches the whole group, as in a terminal). Output (stdout and
# stderr together) is collected by a reader thread.
#
# On Windows the command runs in Git Bash (TUTORIAL_BASH, by default
# C:/Program Files/Git/bin/bash.exe). Windows has no SIGINT for another
# process group, so scenarios that press Ctrl-C are tagged @ctrl_c and skipped
# there; processes are stopped by ending their process tree.
class TutorialProcess
  POLL = 0.05
  WINDOWS = Gem.win_platform?
  BASH = WINDOWS ? ENV.fetch('TUTORIAL_BASH', 'C:/Program Files/Git/bin/bash.exe') : 'bash'
  GROUP = WINDOWS ? { new_pgroup: true } : { pgroup: true }

  attr_reader :command

  # Runs +command+ to completion; kills it after +timeout+ seconds.
  def self.run(command, directory, env, timeout)
    process = new(command, directory, env)
    process.wait(timeout)
    process
  end

  def initialize(command, directory, env)
    @command = command
    @mutex = Mutex.new
    @output = +''
    stdin, out, @thread = Open3.popen2e(env, BASH, '-c', command, chdir: directory, **GROUP)
    stdin.close
    @reader = Thread.new { out.each_line { |line| @mutex.synchronize { @output << line } } }
  end

  def pid = @thread.pid

  def output = @mutex.synchronize { @output.dup }

  def running? = @thread.alive?

  # Exit status; nil while running.
  def status = running? ? nil : @thread.value

  def success? = status&.success?

  def timed_out? = @timed_out == true

  # Waits for the process to exit; after +timeout+ seconds stops it and
  # marks it as timed out.
  def wait(timeout)
    return status if @thread.join(timeout)

    @timed_out = true
    stop
    status
  end

  # Waits until the output satisfies the block (given the whole output so
  # far) or the timeout passes. Returns the block's result.
  def wait_for_output(timeout)
    deadline = now + timeout
    loop do
      result = yield output
      return result if result
      return @reader.join(2) && yield(output) unless running?
      return nil if now > deadline

      sleep POLL
    end
  end

  # Ctrl-C (SIGINT to the process group); SIGKILL after +grace+ seconds.
  def interrupt(grace = 10)
    signal(:INT)
    return if @thread.join(grace)

    signal(:KILL)
    @thread.join
  end

  def stop
    interrupt(5) if running?
    @reader.join(2)
  end

  def describe
    state = if running? then 'still running'
            elsif timed_out? then 'timed out'
            else "exit status #{status.exitstatus.inspect}"
            end
    "#{command} (#{state}); output:\n#{output}"
  end

  private

  def signal(name)
    return kill_tree if WINDOWS

    Process.kill(name, -pid)
  rescue Errno::ESRCH
    nil
  end

  # Windows: ends the shell and every process it started.
  def kill_tree
    system('taskkill', '/T', '/F', '/PID', pid.to_s, %i[out err] => File::NULL)
  end

  def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
end
