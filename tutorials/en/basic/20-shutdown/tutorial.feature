Feature: Shutting down cleanly
  The reader ends the spin loop from the code and with Ctrl-C, cleaning up resources.

  Scenario: The program shuts ROS 2 down itself after three steps
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby graceful.rb 3"
    Then the command succeeds
    And the output contains "Working... (3)"
    And the output does not contain "Working... (4)"
    And the output contains "Shutdown callback: context shut down"
    And the output contains "Cleaning up: canceling the timer"
    And the output contains "Done, ok? = false"

  @ctrl_c
  Scenario: Ctrl-C interrupts the loop and the ensure block cleans up
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby graceful.rb" in the background
    Then "ruby graceful.rb" prints "Working... (2)"
    When I press Ctrl-C in "ruby graceful.rb"
    Then "ruby graceful.rb" exits successfully
    And "ruby graceful.rb" prints "Got Ctrl-C"
    And "ruby graceful.rb" prints "Shutdown callback: context shut down"
    And "ruby graceful.rb" prints "Cleaning up: canceling the timer"
    And "ruby graceful.rb" prints "Done, ok? = false"
