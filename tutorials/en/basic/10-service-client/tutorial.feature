Feature: Service client
  The reader calls a service from their own program and waits for the response.

  Scenario: The client waits for the server and gets the sum
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I start "ruby add_two_ints_client.rb 20 22" in the background
    Then "ruby add_two_ints_client.rb 20 22" prints "Service not available, waiting again..."
    When I start "ruby add_two_ints_server.rb" in the background
    Then "ruby add_two_ints_client.rb 20 22" exits successfully
    And "ruby add_two_ints_client.rb 20 22" prints "20 + 22 = 42"
