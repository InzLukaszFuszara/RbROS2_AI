# frozen_string_literal: true

require 'test_helper'
require 'open3'
require 'timeout'

# Shutdown callbacks of processes stopped with Ctrl-C: they run before the
# process exits, whether the program handles Interrupt or not.
class TestShutdown < Minitest::Test
  LIB = File.expand_path('../../lib', __dir__)

  # Windows has no SIGINT for one process: Ruby's Process.kill(:INT) there
  # sends Ctrl-C to the whole console, which also stops the test runner.
  def setup
    skip 'Ctrl-C cannot be sent to a single process on Windows' if Gem.win_platform?
  end

  PROLOGUE = <<~RUBY
    $stdout.sync = true
    require 'rbros2'
    RbROS2.init
    node = RbROS2::Node.new("rbros2_shutdown_\#{Process.pid}")
    RbROS2.on_shutdown { puts 'on_shutdown' }
    # Prints "ready" once spinning.
    started = false
    timer = node.create_wall_timer(RbROS2::Duration.new(0, 50_000_000)) do
      puts 'ready' unless started
      started = true
    end
  RUBY

  RESCUED = <<~RUBY.freeze
    #{PROLOGUE}
    begin
      RbROS2.spin(node)
    rescue Interrupt
      puts 'interrupt'
    ensure
      RbROS2.shutdown if RbROS2.ok?
    end
    puts 'end'
  RUBY

  UNHANDLED = <<~RUBY.freeze
    #{PROLOGUE}
    RbROS2.spin(node)
  RUBY

  # Runs +script+, sends SIGINT once it prints "ready"; returns its output
  # (without rclcpp log lines) and exit status.
  def run_and_interrupt(script)
    Open3.popen2e(RbConfig.ruby, '-I', LIB, '-e', script) do |stdin, output, thread|
      stdin.close
      lines = []
      Timeout.timeout(30) do
        loop do
          lines << output.gets
          break if lines.last.nil? || lines.last == "ready\n"
        end
        Process.kill(:INT, thread.pid)
        lines.concat(output.readlines)
      end
      [lines.compact.grep_v(/signal_handler/).join, thread.value]
    end
  end

  def test_on_shutdown_runs_on_ctrl_c
    5.times do
      output, status = run_and_interrupt(RESCUED)

      assert_predicate status, :success?, "exit status #{status.inspect}; output:\n#{output}"
      # on_shutdown runs in the rclcpp signal handler's shutdown or at exit.
      assert_equal %w[end interrupt on_shutdown ready], output.lines.map(&:chomp).sort
    end
  end

  def test_on_shutdown_runs_on_unhandled_ctrl_c
    output, status = run_and_interrupt(UNHANDLED)

    refute_predicate status, :success?
    assert_includes output.lines, "on_shutdown\n", output
  end
end
