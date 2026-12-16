# frozen_string_literal: true

require 'minitest/autorun'
require 'rbros2'
require_relative 'watchdog'

# Initializes the global context once for the whole test run.
RbROS2.init unless RbROS2.ok?
Minitest.after_run { RbROS2.shutdown if RbROS2.ok? }
