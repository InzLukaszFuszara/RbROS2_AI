# frozen_string_literal: true

# Steps of the tutorial features, in Polish (# language: pl). A command in a
# step is exactly what the reader types in a terminal opened in the tutorial
# directory (after `source /opt/ros/jazzy/setup.bash`).

def tutorial_timeout = TutorialEnvironment::TIMEOUT

def expect_output(process, text, timeout: tutorial_timeout, count: 1)
  found = process.wait_for_output(timeout) { |output| output.scan(text).size >= count }
  raise "#{text.inspect} not printed#{" #{count} times" if count > 1}: #{process.describe}" unless found
end

def last_command
  @tutorial.last || raise('no command was run in the foreground yet')
end

Given('aktywne środowisko ROS 2 Jazzy z gemem rbros2') do
  @tutorial.run(%(ruby -e "require 'rbros2'; puts RbROS2::VERSION"), timeout: 30)
  raise "gem rbros2 cannot be loaded: #{last_command.describe}" unless last_command.success?
end

When('wykonam {string}') do |command|
  @tutorial.run(command)
end

When('wykonam:') do |script|
  @tutorial.run(script)
end

When('uruchomię w tle {string}') do |command|
  @tutorial.start(command)
end

When('naciśnę Ctrl-C w {string}') do |command|
  @tutorial.process(command).interrupt
end

Then('polecenie kończy się sukcesem') do
  raise "command failed: #{last_command.describe}" unless last_command.success?
end

Then('polecenie kończy się błędem') do
  raise "command should fail: #{last_command.describe}" if last_command.success? || last_command.timed_out?
end

Then('wyjście zawiera {string}') do |text|
  raise "#{text.inspect} not printed: #{last_command.describe}" unless last_command.output.include?(text)
end

Then('wyjście nie zawiera {string}') do |text|
  raise "#{text.inspect} printed: #{last_command.describe}" if last_command.output.include?(text)
end

Then('wyjście pasuje do wzorca {string}') do |pattern|
  raise "/#{pattern}/ not matched: #{last_command.describe}" unless Regexp.new(pattern).match?(last_command.output)
end

Then('{string} wypisze {string}') do |command, text|
  expect_output(@tutorial.process(command), text)
end

Then('{string} wypisze {string} co najmniej {int} razy') do |command, text, count|
  expect_output(@tutorial.process(command), text, count: count)
end

Then('{string} wypisze wzorzec {string}') do |command, pattern|
  expect_output(@tutorial.process(command), Regexp.new(pattern))
end

Then('{string} nie wypisze {string}') do |command, text|
  process = @tutorial.process(command)
  raise "#{text.inspect} printed: #{process.describe}" if process.output.include?(text)
end

Then('{string} kończy się sukcesem') do |command|
  process = @tutorial.process(command)
  process.wait(tutorial_timeout)
  raise "process failed: #{process.describe}" unless process.success?
end

# Repeats a command (e.g. a `ros2` query racing with discovery) until its
# output contains the text.
Then('w ciągu {int} s polecenie {string} wypisze {string}') do |seconds, command, text|
  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
  loop do
    @tutorial.run(command, timeout: seconds)
    break if last_command.output.include?(text)

    late = Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
    raise "#{text.inspect} not printed: #{last_command.describe}" if late

    sleep 1
  end
end
