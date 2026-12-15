Feature: Namespaces
  The reader checks how a node expands relative, absolute, private and sub-node names.

  Scenario: Expanding topic names in the /robot1 namespace
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby names.rb"
    Then the command succeeds
    And the output contains "status       -> /robot1/status"
    And the output contains "/diagnostics -> /diagnostics"
    And the output contains "~/debug      -> /robot1/arm_controller/debug"
    And the output contains "Sub-node: gripper -> /robot1/gripper/state"
    And the output contains "Expanded service name: /robot1/reset"

  Scenario: The same application moved to another namespace
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby names.rb --ros-args -r __ns:=/robot2"
    Then the command succeeds
    And the output contains "status       -> /robot2/status"
