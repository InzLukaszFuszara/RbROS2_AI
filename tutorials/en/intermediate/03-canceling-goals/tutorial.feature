Feature: Canceling an action goal
  The reader cancels a long goal after a few feedback messages.

  Scenario: The goal is canceled before it ends
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby fibonacci_server.rb" in the background
    And I run "ruby cancel_client.rb"
    Then the command succeeds
    And the output matches "Progress 3: \d+"
    And the output contains "Cancel request: 1 goal(s) canceling"
    And the output matches "Result \(canceled\): \d+ numbers"
    And "ruby fibonacci_server.rb" prints "Goal canceled"
