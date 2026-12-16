Feature: YAML parameter file
  The reader loads node parameters from a YAML file.

  Scenario: Without a file the default values apply
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby drive.rb"
    Then the command succeeds
    And the output contains "Wheels: 2 x 0.05 m"
    And the output contains "Speed: 0.5 m/s, name: robot"

  Scenario: The YAML file overrides the values
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby drive.rb --ros-args --params-file robot.yaml"
    Then the command succeeds
    And the output contains "Wheels: 4 x 0.08 m"
    And the output contains "Speed: 1.5 m/s, name: rover"

  Scenario: Reading the YAML file in code
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby inspect_yaml.rb"
    Then the command succeeds
    And the output contains "/drive: max_speed=1.5, name=rover, wheels.count=4, wheels.radius=0.08"
