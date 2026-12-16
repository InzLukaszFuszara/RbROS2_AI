Feature: Headers, time stamps and arrays
  The reader publishes sensor_msgs/LaserScan with a header and processes the range array.

  Scenario: The subscriber finds the nearest obstacle
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby scan_publisher.rb" in the background
    Then "ruby scan_publisher.rb" prints "Publishing /scan"
    When I run "ruby nearest_obstacle.rb"
    Then the command succeeds
    And the output contains "Frame laser, 5 ranges, nearest 1.0 m at -90°, age OK"
