Feature: Action client
  The reader sends a goal to an action server and handles the response, feedback and result in callbacks.

  Scenario: The client gets feedback and the result
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby fibonacci_server.rb" in the background
    And I run "ruby fibonacci_client.rb 6"
    Then the command succeeds
    And the output contains "Goal accepted"
    And the output contains "Progress: 8 (7 numbers)"
    And the output contains "Result (succeeded): 0 1 1 2 3 5 8"

  Scenario: The client learns that the goal was rejected
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby fibonacci_server.rb" in the background
    And I run "ruby fibonacci_client.rb 99"
    Then the command fails
    And the output contains "Goal rejected"
