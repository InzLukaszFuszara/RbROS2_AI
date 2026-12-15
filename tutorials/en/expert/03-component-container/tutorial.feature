Feature: Component container
  The reader loads a C++ component and a Ruby component into one process.

  Scenario: A C++ Talker and a Ruby Echo in one container
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby container.rb" in the background
    Then "ruby container.rb" prints "Container ready: /ComponentManager"
    When I run "ros2 component load /ComponentManager ruby_tutorial ruby_tutorial::Echo"
    Then the command succeeds
    And the output contains "Loaded component 1 into '/ComponentManager' container node as '/echo'"
    When I run "ros2 component load /ComponentManager composition composition::Talker"
    Then the command succeeds
    And the output contains "as '/talker'"
    And "ruby container.rb" prints "Echo: Hello World: 1"
    When I run "ros2 topic echo --once /echo std_msgs/msg/String"
    Then the output matches "data: 'HELLO WORLD: \d+'"
    When I run "ros2 component list"
    Then the output contains "1  /echo"
    And the output contains "2  /talker"
    When I run "ros2 component unload /ComponentManager 2"
    Then the output contains "Unloaded component 2"
