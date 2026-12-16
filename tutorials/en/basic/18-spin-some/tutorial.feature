Feature: Your own loop with spin_some and spin_once
  The reader handles callbacks in the program's own loop instead of a blocking spin.

  Scenario: The sum of numbers grows step by step
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby manual_loop.rb"
    Then the command succeeds
    And the output contains "Step 1: sum = 1"
    And the output contains "Step 5: sum = 15"
    And the output contains "After spin_once: sum = 115 (/numbers)"
