Feature: ROS graph
  The reader reads nodes, topics and their endpoints from the ROS graph.

  Scenario: The node sees the subscriber started by ros2 topic echo
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby graph_explorer.rb" in the background
    Then "ruby graph_explorer.rb" prints "Waiting for a subscriber of /status..."
    When I start "ros2 topic echo /status std_msgs/msg/String" in the background
    Then "ruby graph_explorer.rb" exits successfully
    And "ruby graph_explorer.rb" prints "Publishers of /status: 1, subscribers: 1"
    And "ruby graph_explorer.rb" prints "/graph_explorer"
    And "ruby graph_explorer.rb" prints "Type of /status: std_msgs/msg/String"
    And "ruby graph_explorer.rb" prints a match of "Subscriber: /\w+ \((reliable|best_effort)\)"
