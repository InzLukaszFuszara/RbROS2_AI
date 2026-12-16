Feature: Publisher (talker)
  The reader publishes messages on the chatter topic and receives them with the ros2 tool.

  @ctrl_c
  Scenario: ros2 topic echo receives a message from talker.rb
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby talker.rb" in the background
    Then "ruby talker.rb" prints "Publishing: 'Hello World: 1'"
    When I run "ros2 topic echo --once /chatter std_msgs/msg/String"
    Then the command succeeds
    And the output matches "data: 'Hello World: \d+'"
    When I press Ctrl-C in "ruby talker.rb"
    Then "ruby talker.rb" exits successfully
