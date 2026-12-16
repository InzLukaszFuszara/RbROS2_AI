# frozen_string_literal: true

require 'minitest'

# Time limit for every test, so that a test waiting for something that never
# happens (e.g. a service response lost by the middleware) fails instead of
# hanging the whole run.
#
# After RBROS2_TEST_TIMEOUT seconds (default 180) the test's thread gets a
# TestWatchdog::Timeout, which fails the test; teardown runs as usual. When
# the thread cannot be interrupted (stuck in native code without an unblocking
# function), the watchdog waits GRACE seconds more, prints the backtraces of
# all threads, runs the on_abort hooks (e.g. killing child processes) and ends
# the process with exit status 1.
class TestWatchdog
  LIMIT = Float(ENV.fetch('RBROS2_TEST_TIMEOUT', 180))
  GRACE = 30

  # Raised in a test that runs longer than LIMIT. Not a StandardError, so
  # that a +rescue => e+ in the tested code does not swallow it.
  class Timeout < Exception # rubocop:disable Lint/InheritException
  end

  @abort_hooks = []

  class << self
    # Registers a block run before the process is ended.
    def on_abort(&block)
      @abort_hooks << block
    end

    def abort(test)
      warn "\n#{test.class}##{test.name} still running #{GRACE} s after its time limit (#{LIMIT} s); " \
           'backtraces of all threads:'
      Thread.list.each do |thread|
        warn "--- #{thread.inspect}"
        warn((thread.backtrace || []).map { |line| "    #{line}" })
      end
      @abort_hooks.each { |hook| hook.call rescue nil } # rubocop:disable Style/RescueModifier
      $stderr.flush
      exit!(1)
    end
  end

  def initialize(test)
    @mutex = Mutex.new
    @done = false
    runner = Thread.current
    @thread = Thread.new do
      sleep LIMIT
      @mutex.synchronize do
        runner.raise(Timeout, "test did not finish in #{LIMIT} s (RBROS2_TEST_TIMEOUT)") unless @done
      end
      sleep GRACE
      self.class.abort(test) unless @mutex.synchronize { @done }
    end
    @thread.name = 'test watchdog'
  end

  def stop
    @mutex.synchronize { @done = true }
    @thread.kill
    @thread.join
  end

  # Runs every Minitest::Test under a watchdog.
  module Test
    def run
      watchdog = TestWatchdog.new(self)
      super
    rescue TestWatchdog::Timeout => e
      # Arrived after Minitest stopped capturing the test's exceptions.
      failures << Minitest::UnexpectedError.new(e)
      Minitest::Result.from(self)
    ensure
      watchdog&.stop
    end
  end

  Minitest::Test.prepend(Test)
end
