Feature: Messages
  The reader loads message types, creates, compares and serializes messages.

  Scenario: Working with geometry_msgs messages
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby messages.rb"
    Then the command succeeds
    And the output contains "Default: 0.0"
    And the output contains "Speed: 0.5 m/s, turn: 1.2 rad/s"
    And the output contains "Equal: true"
    And the output contains "Hash: linear, angular -> x=0.5"
    And the output contains "Vertices: 3"
    And the output contains "Point fields: x, y, z"
    And the output contains "CDR: 52 bytes"
    And the output contains "Equal after deserialization: true"
