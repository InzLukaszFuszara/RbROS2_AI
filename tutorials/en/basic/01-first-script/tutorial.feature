Feature: First script
  The reader installs the gem, runs a first script and sees the ROS 2 life cycle.

  Scenario: The script initializes and shuts down ROS 2
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby hello.rb"
    Then the command succeeds
    And the output matches "rbros2 \d+\.\d+\.\d+"
    And the output contains "ROS 2 running: true"
    And the output contains "After shutdown: false"
