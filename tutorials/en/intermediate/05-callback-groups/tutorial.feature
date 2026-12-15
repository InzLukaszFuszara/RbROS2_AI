Feature: Callback groups and the multi-threaded executor
  The reader calls a service synchronously from a timer callback without a deadlock.

  Scenario: Three synchronous service calls from a timer
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby add_two_ints_server.rb" in the background
    And I run "ruby sync_call_in_callback.rb"
    Then the command succeeds
    And the output matches "Executor threads: \d+, service: /add_two_ints"
    And the output contains "Call 1: ready -> 11"
    And the output contains "Call 2: ready -> 12"
    And the output contains "Call 3: ready -> 13"

  Scenario: A client in the timer's group gets no response in time
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby add_two_ints_server.rb" in the background
    And I run "ruby sync_call_in_callback.rb one-group"
    Then the command succeeds
    And the output contains "Call 1: timeout -> -"
    And the output does not contain "ready"
