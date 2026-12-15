Feature: Changing parameters at run time
  The reader validates parameter changes and reacts to accepted ones.

  Scenario: A valid value is accepted, an invalid one rejected
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby speed_limiter.rb" in the background
    Then "ruby speed_limiter.rb" prints "Ready for parameter changes"
    When I run "ros2 param set /speed_limiter max_speed 2.5"
    Then the command succeeds
    And the output contains "Set parameter successful"
    And "ruby speed_limiter.rb" prints "New value of max_speed = 2.5"
    When I run "ros2 param set /speed_limiter max_speed 9.0"
    Then the output contains "max_speed must be within 0..5"
    When I run "ros2 param get /speed_limiter max_speed"
    Then the output contains "Double value is: 2.5"
