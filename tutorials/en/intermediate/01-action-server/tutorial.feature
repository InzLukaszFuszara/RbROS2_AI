Feature: Action server
  The reader provides the Fibonacci action with feedback and calls it with the ros2 tool.

  Scenario: ros2 action send_goal gets feedback and the result
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby fibonacci_server.rb" in the background
    Then "ruby fibonacci_server.rb" prints "Action server ready"
    When I run "ros2 action send_goal --feedback /fibonacci example_interfaces/action/Fibonacci '{order: 5}'"
    Then the command succeeds
    And the output contains "Goal accepted"
    And the output contains "Feedback:"
    And the output contains "Goal finished with status: SUCCEEDED"
    And the output matches "sequence:\n- 0\n- 1\n- 1\n- 2\n- 3\n- 5"
    And "ruby fibonacci_server.rb" prints "Goal succeeded: [0, 1, 1, 2, 3, 5]"

  Scenario: The server rejects an invalid goal
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby fibonacci_server.rb" in the background
    Then "ruby fibonacci_server.rb" prints "Action server ready"
    When I run "ros2 action send_goal /fibonacci example_interfaces/action/Fibonacci '{order: 0}'"
    Then the output contains "Goal was rejected."
