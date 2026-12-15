Feature: Parameters of another node
  The reader reads, changes and lists the parameters of a remote node with SyncParametersClient.

  Scenario: The configurator changes the robot's wheel radius
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby robot_config.rb" in the background
    Then "ruby robot_config.rb" prints "Robot configuration ready"
    When I run "ruby configurator.rb"
    Then the command succeeds
    And the output contains "robot_name = \"r2\" (string)"
    And the output contains "wheel_radius = 0.05 (double)"
    And the output contains "sensors = [\"lidar\", \"camera\"] (string_array)"
    And the output contains "Changes successful: [true, true]"
    And the output contains "Parameters of the remote node: robot_name, sensors, start_type_description_service, use_sim_time, wheel_radius"
    And the output contains "New radius: 0.07"
    When I run "ros2 param get /robot_config robot_name"
    Then the output contains "String value is: r3"
