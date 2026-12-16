Feature: Managed node (lifecycle)
  The reader takes a node through its life-cycle states with the ros2 lifecycle tool.

  Scenario: Configure, activate, deactivate and clean up
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby managed_camera.rb" in the background
    Then "ruby managed_camera.rb" prints "Initial state: unconfigured"
    Then within 20 s the command "ros2 lifecycle get /camera" prints "unconfigured [1]"
    When I run "ros2 lifecycle set /camera configure"
    Then the output contains "Transitioning successful"
    And "ruby managed_camera.rb" prints "Camera configured"
    When I run "ros2 lifecycle set /camera activate"
    Then the output contains "Transitioning successful"
    When I run "ros2 topic echo --once /frames std_msgs/msg/String"
    Then the output matches "data: frame \d+"
    When I run "ros2 lifecycle set /camera deactivate"
    Then "ruby managed_camera.rb" prints "Camera paused"
    When I run "ros2 lifecycle set /camera cleanup"
    Then "ruby managed_camera.rb" prints "Resources released"
    When I run "ros2 lifecycle get /camera"
    Then the output contains "unconfigured [1]"
