# frozen_string_literal: true

require 'test_helper'
require 'open3'

# Ruby processes that exit with RbROS2 objects still alive: Ruby frees them
# outside the GC, and destructors calling Ruby callbacks must not run Ruby code.
class TestExit < Minitest::Test
  LIB = File.expand_path('../../lib', __dir__)

  # Nodes with sim time active and jump callbacks registered; at exit
  # ~Node disables the ROS time override, which fires the jump callbacks.
  JUMP_CALLBACKS = <<~RUBY
    require 'rbros2'
    RbROS2.init
    $keep = Array.new(5) do |i|
      node = RbROS2::Node.new("rbros2_exit_\#{Process.pid}_\#{i}")
      calls = []
      handler = node.clock.create_jump_callback(RbROS2::JumpThreshold.new(on_clock_change: true),
                                                pre: -> { calls << :pre }, post: ->(jump) { calls << jump })
      node.set_parameter(RbROS2::Parameter.new('use_sim_time', true))
      deadline = Time.now + 10
      RbROS2.spin_some(node) until calls.size >= 2 || Time.now > deadline
      abort 'sim time not activated' if calls.size < 2
      [node, handler]
    end
    puts 'ready'
  RUBY

  def test_exit_with_jump_callbacks_of_live_nodes
    3.times do
      output, status = Open3.capture2e(RbConfig.ruby, '-I', LIB, '-e', JUMP_CALLBACKS)

      assert_predicate status, :success?, "exit status #{status.inspect}; output:\n#{output}"
      assert_equal "ready\n", output
    end
  end
end
