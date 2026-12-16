Feature: Generic and serialized messages
  The reader relays messages of any type without deserializing them.

  Scenario: The relay forwards messages from /in to /out
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby topic_relay.rb /in /out geometry_msgs/msg/Point" in the background
    Then "ruby topic_relay.rb /in /out geometry_msgs/msg/Point" prints "Relay /in -> /out (geometry_msgs/msg/Point)"
    When I start "ros2 topic pub --rate 5 /in geometry_msgs/msg/Point '{x: 1.5, y: 2.0}'" in the background
    Then "ruby topic_relay.rb /in /out geometry_msgs/msg/Point" prints "Relayed 28 bytes (1)"
    When I run "ros2 topic echo --once /out geometry_msgs/msg/Point"
    Then the output contains "x: 1.5"
    And the output contains "y: 2.0"
    And "ruby topic_relay.rb /in /out geometry_msgs/msg/Point" prints "Peek: #<geometry_msgs/msg/Point x=1.5, y=2.0, z=0.0>"
