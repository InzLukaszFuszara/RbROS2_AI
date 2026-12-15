Feature: Quality of service (QoS)
  The reader uses transient_local durability so a late subscriber gets the last message.

  Scenario: A late subscriber gets a message published earlier
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby map_publisher.rb" in the background
    Then "ruby map_publisher.rb" prints "Published once; durability: transient_local, reliability: reliable, depth: 1"
    When I run "ruby late_subscriber.rb"
    Then the command succeeds
    And the output contains "Map: floor 1"
    When I run "ros2 topic echo --once --qos-durability transient_local --qos-reliability reliable /map_name std_msgs/msg/String"
    Then the output contains "data: floor 1"
