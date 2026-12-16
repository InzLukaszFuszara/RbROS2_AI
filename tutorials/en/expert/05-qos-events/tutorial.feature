Feature: QoS events
  The reader reacts to missed deadlines and to incompatible QoS profiles.

  Scenario: The deadline is missed and a best effort publisher is incompatible
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby qos_events.rb"
    Then the command succeeds
    And the output contains "Incompatible QoS, policy: reliability"
    And the output contains "Heartbeat: 1"
    And the output contains "Deadline missed! total: 1"
    And the output contains "Publisher missed its deadline (1)"
