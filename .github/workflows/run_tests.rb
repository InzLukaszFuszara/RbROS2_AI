# frozen_string_literal: true

# Runs every test file in its own process with a time limit (Windows CI), so
# one hanging file does not hide the results of the others.
require 'rbconfig'

LIMIT = 300
failed = []
Dir['test/**/test_*.rb'].sort.each do |file|
  puts "=== #{file}"
  $stdout.flush
  pid = Process.spawn(RbConfig.ruby, '-Ilib', '-Itest', file, '-v')
  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + LIMIT
  status = nil
  until (status = Process.wait2(pid, Process::WNOHANG)&.last)
    if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      Process.kill(:KILL, pid)
      Process.wait(pid)
      puts "::error::#{file} timed out after #{LIMIT} s"
      break
    end
    sleep 1
  end
  failed << file unless status&.success?
end
puts "::error::failed: #{failed.join(', ')}" unless failed.empty?
exit(failed.empty? ? 0 : 1)
