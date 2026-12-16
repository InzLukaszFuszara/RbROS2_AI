Feature: Simulated time
  The reader drives the node's time from the /clock topic, as in a simulator.

  Scenario: A node with use_sim_time follows the accelerated clock
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby sim_clock.rb" in the background
    Then "ruby sim_clock.rb" prints "Publishing /clock"
    When I run "ruby sim_aware.rb --ros-args -p use_sim_time:=true"
    Then the command succeeds
    And the output contains "Simulated time active: true"
    And the output matches "ROS time: 10[0-3]\d\.\d s"
    And the output matches "Time jumped by -[23]\d\.\d s"
    And the output contains "Ticks per real second: more than 3"

  Scenario: Without use_sim_time the node uses the system time
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby sim_aware.rb"
    Then the command succeeds
    And the output contains "Simulated time active: false"
    And the output contains "Ticks per real second: less than 3"
