Feature: First node
  The reader creates a node in a namespace and reads its names.

  Scenario: The node introduces itself and logs a message
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby my_node.rb"
    Then the command succeeds
    And the output contains "Name: my_node"
    And the output contains "Namespace: /demo"
    And the output contains "Fully qualified name: /demo/my_node"
    And the output contains "[INFO]"
    And the output contains "[demo.my_node]: Node ready"
