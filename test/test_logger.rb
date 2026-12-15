# frozen_string_literal: true

require 'test_helper'

class TestLogger < Minitest::Test
  def setup
    @logger = RbROS2.get_logger('rbros2_test')
  end

  def test_child
    assert_equal 'rbros2_test.child', @logger.get_child('child').name
  end

  def test_level
    @logger.level = :error

    assert_equal :error, @logger.effective_level
    assert_raises(ArgumentError) { @logger.level = :loud }
  end

  def test_log_methods
    %i[debug info warn error fatal].each { |level| assert_nil @logger.public_send(level, 'msg') }
  end
end
