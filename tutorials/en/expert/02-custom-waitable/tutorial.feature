Feature: Custom Waitable
  The reader adds a custom event source, fed from other threads, to the executor.

  Scenario: Jobs from threads run in the executor next to a timer
    Given an active ROS 2 Jazzy environment with the rbros2 gem
    When I run "ruby job_queue.rb"
    Then the command succeeds
    And the output contains "Job from thread 0 ran in the executor (1/3)"
    And the output contains "Job from thread 2 ran in the executor (3/3)"
    And the output contains "Timer still running"
    And the output contains "Ran 3 jobs"
