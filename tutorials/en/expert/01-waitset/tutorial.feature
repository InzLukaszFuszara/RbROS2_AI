Feature: Wait set
  The reader waits for messages and a guard condition without an executor.

  Scenario: The loop handles messages, timeouts and the alarm
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby wait_set_loop.rb" in the background
    Then "ruby wait_set_loop.rb" prints "Waiting for events"
    When I start "ros2 topic pub --rate 2 /commands std_msgs/msg/String '{data: forward}'" in the background
    Then "ruby wait_set_loop.rb" exits successfully
    And "ruby wait_set_loop.rb" prints "Command: forward"
    And "ruby wait_set_loop.rb" prints "Alarm from another thread!"
    And "ruby wait_set_loop.rb" prints "Received commands: forward"
