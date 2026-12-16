# frozen_string_literal: true

# Steps of the tutorial features, in Polish (# language: pl) and English.
# A command in a step is exactly what the reader types in a terminal opened in
# the tutorial directory (after `source /opt/ros/jazzy/setup.bash`).

def tutorial_timeout = TutorialEnvironment::TIMEOUT

def expect_output(process, text, timeout: tutorial_timeout, count: 1)
  found = process.wait_for_output(timeout) { |output| output.scan(text).size >= count }
  raise "#{text.inspect} not printed#{" #{count} times" if count > 1}: #{process.describe}" unless found
end

def last_command
  @tutorial.last || raise('no command was run in the foreground yet')
end

# Defines one step with its Polish and English wording.
def tutorial_step(polish, english, &)
  Given(polish, &)
  Given(english, &)
end

tutorial_step('aktywne środowisko ROS 2 Jazzy z gemem rbros2',
              'an active ROS 2 Jazzy environment with the rbros2 gem') do
  @tutorial.run(%(ruby -e "require 'rbros2'; puts RbROS2::VERSION"), timeout: 30)
  raise "gem rbros2 cannot be loaded: #{last_command.describe}" unless last_command.success?
end

tutorial_step('wykonam {string}', 'I run {string}') do |command|
  @tutorial.run(command)
end

tutorial_step('wykonam:', 'I run:') do |script|
  @tutorial.run(script)
end

tutorial_step('uruchomię w tle {string}', 'I start {string} in the background') do |command|
  @tutorial.start(command)
end

tutorial_step('naciśnę Ctrl-C w {string}', 'I press Ctrl-C in {string}') do |command|
  @tutorial.process(command).interrupt
end

tutorial_step('polecenie kończy się sukcesem', 'the command succeeds') do
  raise "command failed: #{last_command.describe}" unless last_command.success?
end

tutorial_step('polecenie kończy się błędem', 'the command fails') do
  raise "command should fail: #{last_command.describe}" if last_command.success? || last_command.timed_out?
end

tutorial_step('wyjście zawiera {string}', 'the output contains {string}') do |text|
  raise "#{text.inspect} not printed: #{last_command.describe}" unless last_command.output.include?(text)
end

tutorial_step('wyjście nie zawiera {string}', 'the output does not contain {string}') do |text|
  raise "#{text.inspect} printed: #{last_command.describe}" if last_command.output.include?(text)
end

tutorial_step('wyjście pasuje do wzorca {string}', 'the output matches {string}') do |pattern|
  raise "/#{pattern}/ not matched: #{last_command.describe}" unless Regexp.new(pattern).match?(last_command.output)
end

tutorial_step('{string} wypisze {string}', '{string} prints {string}') do |command, text|
  expect_output(@tutorial.process(command), text)
end

tutorial_step('{string} wypisze {string} co najmniej {int} razy',
              '{string} prints {string} at least {int} times') do |command, text, count|
  expect_output(@tutorial.process(command), text, count: count)
end

tutorial_step('{string} wypisze wzorzec {string}', '{string} prints a match of {string}') do |command, pattern|
  expect_output(@tutorial.process(command), Regexp.new(pattern))
end

tutorial_step('{string} nie wypisze {string}', '{string} has not printed {string}') do |command, text|
  process = @tutorial.process(command)
  raise "#{text.inspect} printed: #{process.describe}" if process.output.include?(text)
end

tutorial_step('{string} kończy się sukcesem', '{string} exits successfully') do |command|
  process = @tutorial.process(command)
  process.wait(tutorial_timeout)
  raise "process failed: #{process.describe}" unless process.success?
end

# Repeats a command (e.g. a `ros2` query racing with discovery) until its
# output contains the text.
tutorial_step('w ciągu {int} s polecenie {string} wypisze {string}',
              'within {int} s the command {string} prints {string}') do |seconds, command, text|
  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
  loop do
    @tutorial.run(command, timeout: seconds)
    break if last_command.output.include?(text)

    late = Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
    raise "#{text.inspect} not printed: #{last_command.describe}" if late

    sleep 1
  end
end
