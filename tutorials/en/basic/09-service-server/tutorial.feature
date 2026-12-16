Feature: Service server
  The reader provides the AddTwoInts service and calls it with the ros2 tool.

  Scenario: ros2 service call gets the sum
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby add_two_ints_server.rb" in the background
    Then "ruby add_two_ints_server.rb" prints "Service ready: /add_two_ints"
    When I run "ros2 service call /add_two_ints example_interfaces/srv/AddTwoInts '{a: 2, b: 40}'"
    Then the command succeeds
    And the output contains "sum=42"
    And "ruby add_two_ints_server.rb" prints "Request: a=2 b=40, sum=42"
