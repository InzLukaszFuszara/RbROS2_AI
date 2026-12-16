Feature: Logging
  The reader uses logging levels, a child logger and the _once/_skipfirst variants.

  Scenario: Messages appear according to the level and the variant
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby logging.rb"
    Then the command succeeds
    And the output does not contain "Hidden"
    And the output contains "[INFO] "
    And the output contains "[WARN] "
    And the output contains "[ERROR] "
    And the output contains "[DEBUG] "
    And the output contains "Effective level: debug"
    And the output contains "Child logger: logging_demo.motor"
    And the output contains "Only once (iteration 0)"
    And the output does not contain "Only once (iteration 1)"
    And the output does not contain "Skipping the first (iteration 0)"
    And the output contains "Skipping the first (iteration 2)"

  Scenario: Logging level from the command line
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby logging.rb --ros-args --log-level debug"
    Then the command succeeds
    And the output contains "Hidden: the default level is INFO"
