Feature: Multiple nodes in one process
  The reader adds two nodes to one executor.

  Scenario: The monitor receives sensor readings in the same process
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby two_nodes.rb"
    Then the command succeeds
    And the output contains "[monitor]: Temperature: 21.5 °C"
    And the output contains "[monitor]: Temperature: 23.5 °C"
    And the output contains "Average: 22.33 °C from /temperature"
