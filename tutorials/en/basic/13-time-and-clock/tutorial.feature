Feature: Time and clock
  The reader uses Duration, Time and the node clock.

  Scenario: Time arithmetic and sleeping on a clock
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby time.rb"
    Then the command succeeds
    And the output contains "Half a second: 0.5 s = 500000000 ns"
    And the output contains "Sum: 1.0 s, product: 1.5 s"
    And the output contains "Comparison: true"
    And the output contains "Node clock: ros_time"
    And the output contains "At least 0.5 s passed: true"
    And the output contains "sec=true, nanosec<1e9: true"
    And the output contains "Monotonic clock: steady_time"
