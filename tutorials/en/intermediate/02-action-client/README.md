---
title: Action client
summary: Send a goal to an action server and handle the response, feedback and result with SendGoalOptions callbacks.
---

## Code

The server from the previous tutorial is copied into this directory
(`fibonacci_server.rb`). The client:

<!-- file: fibonacci_client.rb -->

## How it works

- `RbROS2::Action.create_client(node, type, name)` creates an action client.
- `wait_for_action_server(timeout)` waits for the server and returns
  `true`/`false`.
- `RbROS2::Action::SendGoalOptions` collects three callbacks:
  - `goal_response_callback(goal_handle)` - the handle of the accepted goal,
    or `nil` when the server rejected it;
  - `feedback_callback(goal_handle, feedback)` - every feedback message;
  - `result_callback(wrapped)` - the result: `wrapped.code` (`:succeeded`,
    `:aborted`, `:canceled`) and `wrapped.result`.
- `async_send_goal(goal, options)` sends the goal; the callbacks run in the
  `RbROS2.spin` loop, which we end once the result arrives.

The same flow can be written without callbacks, waiting on `Future`
objects - see `examples/action_client.rb` in the repository and the next
tutorial.

## Running it

```bash
ruby fibonacci_server.rb
```

In a second terminal:

```bash
ruby fibonacci_client.rb 6
```

```text
[INFO] [...] [fibonacci_client]: Goal accepted
[INFO] [...] [fibonacci_client]: Progress: 1 (3 numbers)
...
[INFO] [...] [fibonacci_client]: Progress: 8 (7 numbers)
[INFO] [...] [fibonacci_client]: Result (succeeded): 0 1 1 2 3 5 8
```

A goal outside 1-40 is rejected and the program exits with code 1:

```bash
ruby fibonacci_client.rb 99
```

```text
[INFO] [...] [fibonacci_client]: Goal rejected
```
