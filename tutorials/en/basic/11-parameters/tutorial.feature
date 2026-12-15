Feature: Parameters
  The reader declares parameters with default values and overrides them from the command line.

  Scenario: Default values
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby greeter.rb"
    Then the command succeeds
    And the output contains "Hello, world."
    And the output contains "Has 'name': true, has 'speed': false"
    And the output contains "Description of 'name': Who we greet"

  Scenario: Values from the command line
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby greeter.rb --ros-args -p name:=Ruby -p repeat:=3 -p excited:=true"
    Then the command succeeds
    And the output matches "(Hello, Ruby!.*\n.*){3}"
    And the output does not contain "world"
