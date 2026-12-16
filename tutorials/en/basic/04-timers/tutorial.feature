Feature: Timers
  The reader runs a periodic timer and a timer that ends the program.

  Scenario: A timer ticks and a second timer ends the spin loop
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby timers.rb"
    Then the command succeeds
    And the output contains "Tick 1"
    And the output contains "Tick 4"
    And the output matches "Stopped after \d+ ticks"
    And the output contains "Fast timer canceled: true"
