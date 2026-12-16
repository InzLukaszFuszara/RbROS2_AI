---
title: Action server
summary: Provide the Fibonacci action - a long task with progress feedback that the client can cancel.
---

An action is a long task: the client sends a goal, the server accepts or
rejects it, sends feedback while working and a result at the end. The
client can ask to cancel the goal.

The type `example_interfaces/action/Fibonacci` has the goal `order`, and the
feedback and result contain the `sequence`.

## Code

<!-- file: fibonacci_server.rb -->

## How it works

- `RbROS2::ActionDefinition.load(...)` loads the action type with the classes
  `Goal`, `Result` and `Feedback`.
- `RbROS2::Action.create_server(node, type, name, handle_goal:, handle_cancel:, handle_accepted:)`
  takes three callbacks (like `rclcpp_action::create_server`):
  - `handle_goal` decides about the goal: `:accept_and_execute`,
    `:accept_and_defer` or `:reject`;
  - `handle_cancel` decides about a cancel request: `:accept` or `:reject`;
  - `handle_accepted` gets the handle of the accepted goal (`ServerGoalHandle`).
- The task runs in its own Ruby thread, because callbacks should not block
  the executor - otherwise the server could not handle a cancel request.
- The goal handle: `goal`, `publish_feedback`, `canceling?`, `executing?`
  and the ending: `succeed`, `abort` or `canceled` with the result as a
  `Hash` or a `Fibonacci::Result` object.

## Running it

```bash
ruby fibonacci_server.rb
```

Send a goal from a second terminal and watch the progress:

```bash
ros2 action send_goal --feedback /fibonacci example_interfaces/action/Fibonacci '{order: 5}'
```

```text
Goal accepted with ID: ...

Feedback:
    sequence:
- 0
- 1
- 1
...
Result:
    sequence:
- 0
- 1
- 1
- 2
- 3
- 5

Goal finished with status: SUCCEEDED
```

The server rejects the goal `order: 0`:

```bash
ros2 action send_goal /fibonacci example_interfaces/action/Fibonacci '{order: 0}'
```

```text
Goal was rejected.
```
