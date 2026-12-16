Feature: Parameter events
  The reader watches parameter changes of another node with ParameterEventHandler.

  Scenario: The watcher sees max_speed change in another node
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby speed_limiter.rb" in the background
    And I start "ruby param_watcher.rb" in the background
    Then "ruby speed_limiter.rb" prints "Ready for parameter changes"
    And "ruby param_watcher.rb" prints "Watching parameters"
    Then within 30 s the command "ros2 param set /speed_limiter max_speed 3.0" prints "Set parameter successful"
    And "ruby param_watcher.rb" prints "Node /speed_limiter changed max_speed to 3.0"
    And "ruby param_watcher.rb" prints "Event from /speed_limiter: max_speed"
