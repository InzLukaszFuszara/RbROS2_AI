Feature: ROS arguments and remapping
  The reader changes the node name, namespace and topic with --ros-args.

  Scenario: Without ROS arguments
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby remapped_talker.rb 2"
    Then the command succeeds
    And the output contains "Node /talker publishes on /chatter"
    And the output contains "Sent 2 messages"

  Scenario: Remapping the node name, namespace and topic
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby remapped_talker.rb 4 --ros-args -r __node:=chatty -r __ns:=/robot -r chatter:=conversation"
    Then the command succeeds
    And the output contains "Node /robot/chatty publishes on /robot/conversation"
    And the output contains "Sent 4 messages"
