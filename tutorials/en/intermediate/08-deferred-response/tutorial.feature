Feature: Deferred service response
  The reader answers service requests later, from another callback.

  Scenario: The response arrives after the timer fires
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby slow_service.rb" in the background
    Then "ruby slow_service.rb" prints "Slow server ready"
    When I run "ros2 service call /slow_add example_interfaces/srv/AddTwoInts '{a: 7, b: 8}'"
    Then the command succeeds
    And the output contains "sum=15"
    And "ruby slow_service.rb" prints "Accepted request 1: 7 + 8"
    And "ruby slow_service.rb" prints "Answered request 1"
