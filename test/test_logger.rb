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

class TestLoggerVariants < Minitest::Test
  CLOCK = RbROS2::Clock.new(:steady_time)

  def setup
    @logger = RbROS2.get_logger("rbros2_variants_#{name}")
    @logger.level = :debug
  end

  def logged(text, &)
    _out, err = capture_subprocess_io(&)
    err.scan("]: #{text}\n").size
  end

  def test_once
    assert_equal 1, logged('once') { 3.times { @logger.info_once('once') } }
  end

  def test_once_per_call_site
    count = logged('site') do
      @logger.warn_once('site')
      @logger.warn_once('site')
    end

    assert_equal 2, count
  end

  def test_skipfirst
    assert_equal 2, logged('skip') { 3.times { @logger.error_skipfirst('skip') } }
  end

  def test_expression
    count = logged('expr') do
      @logger.info_expression(false, 'expr')
      @logger.info_expression(1, 'expr')
    end

    assert_equal 1, count
  end

  def test_function
    calls = 0
    count = logged('func') do
      @logger.fatal_function(-> { (calls += 1).even? }, 'func')
      @logger.fatal_function(-> { (calls += 1).even? }, 'func')
    end

    assert_equal [1, 2], [count, calls]
  end

  def test_condition_skipped_when_level_disabled
    @logger.level = :error

    assert_nil @logger.debug_function(-> { flunk 'evaluated' }, 'never')
  end

  def test_throttle
    assert_equal 1, logged('thr') { 3.times { @logger.warn_throttle(CLOCK, 60_000, 'thr') } }
    assert_equal 3, logged('fast') { 3.times { @logger.warn_throttle(CLOCK, 0, 'fast') } }
  end

  def test_skipfirst_throttle
    assert_equal 2, logged('sft') { 3.times { @logger.debug_skipfirst_throttle(CLOCK, 0, 'sft') } }
    assert_equal 0, logged('slow') { 3.times { @logger.debug_skipfirst_throttle(CLOCK, 60_000, 'slow') } }
  end

  def test_unknown_level
    assert_raises(ArgumentError) { @logger.send(:native_log_conditional, :loud, :once, 'x', nil, nil, 'm') }
  end
end
