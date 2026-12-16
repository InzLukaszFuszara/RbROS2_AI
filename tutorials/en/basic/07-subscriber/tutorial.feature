Feature: Subscriber (listener)
  The reader receives messages sent by ros2 topic pub.

  Scenario: listener.rb receives three messages and exits
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby listener.rb" in the background
    Then "ruby listener.rb" prints "Listening on /chatter"
    When I start "ros2 topic pub --rate 5 /chatter std_msgs/msg/String '{data: Hello}'" in the background
    Then "ruby listener.rb" prints "I heard: [Hello]"
    And "ruby listener.rb" exits successfully
    And "ruby listener.rb" prints "Received 3 messages"
