# frozen_string_literal: true

require 'test_helper'
require 'open3'
require 'timeout'

# Integration tests: examples from +examples/+ run as separate processes and
# talk to each other and to this process over the middleware.
class TestProcesses < Minitest::Test
  ROOT = File.expand_path('../..', __dir__)
  StringMsg = RbROS2::Message.load('std_msgs/msg/String')
  AddTwoInts = RbROS2::ServiceDefinition.load('example_interfaces/srv/AddTwoInts')
  Fibonacci = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
  TIMEOUT = 30
  PERIOD = RbROS2::Duration.new(TIMEOUT)
  # One attempt of until_answered.
  ATTEMPT = RbROS2::Duration.new(5)
  # What the ros2 command line prints while it has not fully discovered a node.
  NOT_DISCOVERED = ['Unable to find container node', 'NodeNameNonExistentError'].freeze

  # Child process with its combined output collected by a reader thread.
  class Child
    # Children not stopped yet; killed if the watchdog ends this process.
    RUNNING = {}.compare_by_identity
    TestWatchdog.on_abort { RUNNING.each_key(&:kill) }

    attr_reader :pid

    def initialize(*command)
      @stdin, @output, @thread = Open3.popen2e(child_env, RbConfig.ruby, *command, chdir: ROOT)
      @stdin.close
      @pid = @thread.pid
      RUNNING[self] = true
      @lines = Queue.new
      @log = +''
      @reader = Thread.new { @output.each_line { |l| (@log << l) && (@lines << l) } }
    end

    # Waits for an output line matching +pattern+; returns its MatchData.
    def expect(pattern, timeout = TIMEOUT)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
      loop do
        left = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
        line = left.positive? && @lines.pop(timeout: left)
        raise Minitest::Assertion, "#{pattern.inspect} not printed; output:\n#{@log}" unless line

        match = pattern.match(line)
        return match if match
      end
    end

    # Waits for the exit status (killing the process after +timeout+).
    def wait(timeout = TIMEOUT)
      return @thread.value if @thread.join(timeout)

      stop
      raise Minitest::Assertion, "process did not exit; output:\n#{@log}"
    end

    def stop
      RUNNING.delete(self)
      return unless @thread.alive?

      # Windows has no SIGINT for a single child process.
      Process.kill(Gem.win_platform? ? :KILL : :INT, @pid)
      Process.kill(:KILL, @pid) unless @thread.join(5)
      @thread.join
      @reader.join(1)
    end

    def kill
      Process.kill(:KILL, @pid)
    rescue SystemCallError
      nil
    end

    def output
      @reader.join(1)
      @log
    end

    private

    def child_env
      { 'RUBYLIB' => [File.join(ROOT, 'lib'), ENV.fetch('RUBYLIB', nil)].compact.join(File::PATH_SEPARATOR),
        'RCUTILS_LOGGING_BUFFERED_STREAM' => '0' }
    end
  end

  def setup
    @suffix = "#{Process.pid}_#{name}"
    @children = []
    @node = RbROS2::Node.new("integration_#{@suffix}")
  end

  def teardown
    @children.each(&:stop)
  end

  def test_talker_to_listener
    topic = "chatter_#{@suffix}"
    listener = example('listener.rb', '3', remap: { 'chatter' => topic })
    listener.expect(/Listening on/)
    talker = example('talker.rb', remap: { 'chatter' => topic })

    3.times { listener.expect(/I heard: \[Hello World: \d+\]/) }

    assert_predicate listener.wait, :success?
    talker.stop
  end

  def test_talker_to_this_process
    topic = "chatter_#{@suffix}"
    received = []
    subscription = @node.create_subscription(StringMsg, topic, 10) { |m| received << m.data }
    example('talker.rb', remap: { 'chatter' => topic })
    spin_until { received.size >= 2 }

    assert_match(/\AHello World: \d+\z/, received.first)
    assert_equal 1, subscription.publisher_count
  end

  def test_this_process_to_listener
    topic = "chatter_#{@suffix}"
    publisher = @node.create_publisher(StringMsg, topic, 10)
    listener = example('listener.rb', '2', remap: { 'chatter' => topic })
    listener.expect(/Listening on/)
    spin_until { publisher.subscription_count.positive? }
    sent = 0
    timer = @node.create_wall_timer(RbROS2::Duration.new(0, 100_000_000)) do
      publisher.publish(StringMsg.new(data: 'from test'))
      sent += 1
    end
    spin_until(-> { "published #{sent}, listener output: #{listener.output.inspect}" }) do
      listener.output.scan('I heard: [from test]').size >= 2
    end

    assert_predicate listener.wait, :success?
    timer.cancel
  end

  def test_service_between_processes
    service = "add_two_ints_#{@suffix}"
    example('add_two_ints_server.rb', remap: { 'add_two_ints' => service }).expect(/Ready/)
    client = example('add_two_ints_client.rb', '40', '2', remap: { 'add_two_ints' => service })

    assert_equal '42', client.expect(/Result of add_two_ints: (-?\d+)/)[1]
    assert_predicate client.wait, :success?
  end

  def test_this_process_calls_service
    service = "add_two_ints_#{@suffix}"
    example('add_two_ints_server.rb', remap: { 'add_two_ints' => service }).expect(/Ready/)
    client = @node.create_client(AddTwoInts, service)

    assert client.wait_for_service(PERIOD)
    future = until_answered { client.async_send_request(AddTwoInts::Request.new(a: -5, b: 3)) }

    assert_equal(-2, future.get.sum)
  end

  def test_action_between_processes
    action = "fibonacci_#{@suffix}"
    example('action_server.rb', remap: { 'fibonacci' => action }).expect(/Ready/)
    client = example('action_client.rb', '4', remap: { 'fibonacci' => action })

    # The server may publish the first feedback before the client learns the id
    # of its goal; the client ignores such feedback.
    client.expect(/Feedback: \[0, 1, 1[,\]]/)

    assert_equal '[0, 1, 1, 2, 3]', client.expect(/Result \(succeeded\): (\[.*\])/)[1]
    assert_predicate client.wait, :success?
  end

  def test_this_process_sends_goal
    action = "fibonacci_#{@suffix}"
    example('action_server.rb', remap: { 'fibonacci' => action }).expect(/Ready/)
    client = RbROS2::Action.create_client(@node, Fibonacci, action)

    assert client.wait_for_action_server(PERIOD)
    goal = until_answered { client.async_send_goal(Fibonacci::Goal.new(order: 3)) }
    result = client.async_get_result(goal.get)

    assert_equal :success, RbROS2.spin_until_future_complete(@node, result, PERIOD)
    assert_equal [0, 1, 1, 2], result.get.result.sequence
  end

  def test_ros2_cli_sends_goal
    require_ros2_cli('action')
    action = "/fibonacci_#{@suffix}"
    example('action_server.rb', remap: { 'fibonacci' => action }).expect(/Ready/)
    output, status = Open3.capture2e('ros2', 'action', 'send_goal', action, Fibonacci.type_name, '{order: 2}')

    assert_predicate status, :success?, output
    assert_match(/Goal finished with status: SUCCEEDED/, output)
  end

  def test_ros2_cli_drives_lifecycle_talker
    require_ros2_cli('lifecycle')
    node = "lc_talker_#{@suffix}"
    topic = "lifecycle_chatter_#{@suffix}"
    talker = example('lifecycle_talker.rb', node_name: node, remap: { 'lifecycle_chatter' => topic })
    talker.expect(/Ready: unconfigured/)
    received = []
    subscription = @node.create_subscription(StringMsg, topic, 10) { |m| received << m.data }

    assert_match(/unconfigured \[1\]/, ros2_lifecycle('get', "/#{node}"))
    assert_match(/Transitioning successful/, ros2_lifecycle('set', "/#{node}", 'configure'))
    talker.expect(/on_configure\(\) is called/)

    assert_match(/- activate \[3\]/, ros2_lifecycle('list', "/#{node}"))
    assert_match(/Transitioning successful/, ros2_lifecycle('set', "/#{node}", 'activate'))
    spin_until { received.any? }

    assert_match(/\ALifecycle HelloWorld #\d+\z/, received.first)
    assert_match(/active \[3\]/, ros2_lifecycle('get', "/#{node}"))
    assert_includes ros2_lifecycle('nodes'), "/#{node}"
    assert_equal 1, subscription.publisher_count
  end

  def test_ros2_cli_loads_components
    require_ros2_cli('component')
    %w[--mt --isolated].each { |mode| check_component_container(mode) }
  end

  def test_remote_parameters
    remote = "parameters_example_#{Process.pid}_#{name.hash.abs}"
    child = example('parameters.rb', node_name: remote, parameters: { 'greeting' => 'Hi' })
    child.expect(/greeting: Hi/)
    parameters = RbROS2::SyncParametersClient.new(@node, remote)

    assert parameters.wait_for_service(PERIOD)
    let_server_match_client

    assert_equal 'Hi', until_returned { parameters.get_parameters(['greeting'], ATTEMPT) }.first.value
    assert until_returned { parameters.set_parameters([RbROS2::Parameter.new('greeting', 'Hello')], ATTEMPT) }
      .first.successful
    refute until_returned { parameters.set_parameters([RbROS2::Parameter.new('greeting', '')], ATTEMPT) }
      .first.successful
    child.expect(/greeting: Hello/)
  end

  def test_benchmark_runs_and_exits_cleanly
    benchmark = example('benchmark.rb', '200', remap: { 'benchmark' => "benchmark_#{@suffix}",
                                                        'benchmark_add' => "benchmark_add_#{@suffix}",
                                                        'benchmark_fibonacci' => "benchmark_fibonacci_#{@suffix}" })
    benchmark.expect(%r{service call round trip\s+\d+ /s})

    assert_predicate benchmark.wait, :success?
  end

  private

  # wait_for_service only says that this client has matched the server. The
  # server process may not have matched this client's response reader yet:
  # rmw_fastrtps then waits for it only for max_blocking_time (100 ms) and
  # drops the response ("client will not receive response"). On slow GitHub
  # runners the server's side of the discovery can lag by seconds (a lost
  # discovery message is resent after the heartbeat period), so a fixed
  # pause is not enough.
  def let_server_match_client
    sleep 1
  end

  # Sends the request made by the block again until it is answered (see
  # let_server_match_client); returns the completed future.
  def until_answered
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + TIMEOUT
    loop do
      future = yield
      status = RbROS2.spin_until_future_complete(@node, future, ATTEMPT)
      return future if status == :success
      raise Minitest::Assertion, "no answer in #{TIMEOUT} s (#{status})" if
        Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
    end
  end

  # Calls the SyncParametersClient method in the block (limited to ATTEMPT)
  # again until it returns a result: the response may be lost (see
  # let_server_match_client), and without a time limit the call would wait
  # for it forever.
  def until_returned
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + TIMEOUT
    loop do
      result = yield
      return result unless result.empty?

      flunk "no answer in #{TIMEOUT} s" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
    end
  end

  def example(script, *args, remap: {}, node_name: nil, parameters: {})
    ros_args = remap.flat_map { |from, to| ['-r', "#{from}:=#{to}"] }
    ros_args += ['-r', "__node:=#{node_name}"] if node_name
    ros_args += parameters.flat_map { |key, value| ['-p', "#{key}:=#{value}"] }
    command = [File.join('examples', script), *args]
    command += ['--ros-args', *ros_args] unless ros_args.empty?
    Child.new(*command).tap { |child| @children << child }
  end

  # Loads a C++ talker and a Ruby listener into the example container with
  # <tt>ros2 component</tt>, then unloads them.
  def check_component_container(mode)
    container = "container_#{@suffix}#{mode.delete('-')}"
    topic = "/component_chatter_#{@suffix}#{mode.delete('-')}"
    child = example('component_container.rb', mode, node_name: container)
    child.expect(/Ready: /)
    talker = ros2_component('load', "/#{container}", 'composition', 'composition::Talker', '-r', "chatter:=#{topic}",
                            node: '/talker')
    listener = ros2_component('load', "/#{container}", 'rbros2_examples', 'rbros2_examples::Listener',
                              '-r', "chatter:=#{topic}", node: '/listener')

    assert_match(%r{Loaded component 1 into '/#{container}' container node as '/talker'}, talker)
    assert_match(%r{Loaded component 2 into .* as '/listener'}, listener)
    child.expect(/I heard: \[Hello World: \d+\]/)

    assert_match(%r{1 +/talker\n.*2 +/listener}m, ros2_component('list', "/#{container}"))
    assert_match(/Unloaded component 1/, ros2_component('unload', "/#{container}", '1'))
    assert_match(%r{\A *2 +/listener\n\z}, ros2_component('list', "/#{container}"))
    child.stop
  end

  # Skips the test without the ros2 command line tools. Starts the ros2
  # daemon first, detached from any pipe: on Windows a daemon started by a
  # command run with Open3.capture2e keeps its output pipe open, and the
  # capture never returns.
  def require_ros2_cli(verb)
    skip 'ros2 command line tools not available' unless system("ros2 #{verb} -h", %i[out err] => File::NULL)
    system('ros2', 'daemon', 'start', %i[out err] => File::NULL)
  end

  # Runs <tt>ros2 component</tt>, retrying while the CLI has not discovered
  # the container yet. The CLI waits for a service response without a time
  # limit, and the container may drop that response (see
  # let_server_match_client): such a call is stopped and repeated. A +load+
  # whose response was lost may still have loaded the component (+node+), so
  # the container's list is checked before loading again.
  def ros2_component(*args, node: nil)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + TIMEOUT
    loop do
      output, status = ros2_with_time_limit('component', *args)
      return output if status&.success?

      loaded = status ? check_not_discovered(output) : node && already_loaded(args[1], node)
      return loaded if loaded

      flunk output if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      sleep 0.5
    end
  end

  # The daemon may know the container's name before its services: other
  # errors fail the test.
  def check_not_discovered(output)
    flunk output unless NOT_DISCOVERED.any? { |text| output.include?(text) }
    nil
  end

  # The output of <tt>ros2 component load</tt> for +node+ when +container+
  # already has it, or nil.
  def already_loaded(container, node)
    id = ros2_component('list', container)[/^ *(\d+) +#{Regexp.escape(node)}$/, 1]
    id && "Loaded component #{id} into '#{container}' container node as '#{node}'"
  end

  # Runs +ros2+ with +args+; returns its output and exit status, or a nil
  # status when it was killed after +limit+ seconds.
  def ros2_with_time_limit(*args, limit: 15)
    Open3.popen2e('ros2', *args) do |stdin, output, thread|
      stdin.close
      reader = Thread.new { output.read }
      finished = thread.join(limit)
      Process.kill(:KILL, thread.pid) unless finished
      status = thread.value
      [reader.join(5) ? reader.value : '', finished && status]
    end
  end

  # Runs <tt>ros2 lifecycle</tt>, retrying while the CLI has not discovered the node yet.
  def ros2_lifecycle(*args)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + TIMEOUT
    loop do
      output, status = Open3.capture2e('ros2', 'lifecycle', *args)
      return output if status.success? && !output.include?('Node not found')

      flunk output if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      sleep 0.5
    end
  end

  def spin_until(describe = nil)
    Timeout.timeout(TIMEOUT) do
      RbROS2.spin_some(@node) until yield
    end
  rescue Timeout::Error
    flunk(describe ? "timed out; #{describe.call}" : 'timed out')
  end
end
