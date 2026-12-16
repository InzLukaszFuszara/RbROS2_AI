---
title: Canceling an action goal
summary: Cancel a long goal after a few feedback messages, waiting for each stage with Future objects.
---

## Code

The server (`fibonacci_server.rb`) as in the tutorial
[Action server](#/en/tutorial/intermediate/01-action-server). The client:

<!-- file: cancel_client.rb -->

## How it works

- Every stage of an action returns a `Future`, which we wait for with
  `RbROS2.spin_until_future_complete`:
  1. `async_send_goal` - a future with the goal handle (`ClientGoalHandle`);
  2. `async_get_result(handle)` - a future with the result;
  3. `async_cancel_goal(handle)` - a future with the answer to the cancel
     request (`action_msgs/srv/CancelGoal_Response`).
- The feedback callback stores the handle after the third message, and the
  loop `RbROS2.spin_some(node) until goal_handle` spins the node until then.
- `goals_canceling` in the answer lists the goals the server started to cancel.
- The server checks `goal_handle.canceling?` at every step and ends the goal
  with `canceled` and a partial result, so the result code is `:canceled`.

## Running it

```bash
ruby fibonacci_server.rb
```

In a second terminal:

```bash
ruby cancel_client.rb
```

```text
[INFO] [...] [cancel_client]: Progress 1: 1
[INFO] [...] [cancel_client]: Progress 2: 2
[INFO] [...] [cancel_client]: Progress 3: 3
[INFO] [...] [cancel_client]: Cancel request: 1 goal(s) canceling
[INFO] [...] [cancel_client]: Result (canceled): 6 numbers
```

The server logs `Goal canceled`.

Your progress values may be shifted: the server sends the first feedback
right after accepting the goal, while the client registers the feedback
callback only after it receives the goal response, so the first message is
sometimes missed.

> You can cancel all goals with `async_cancel_all_goals`, and the goals sent
> before a given time with `async_cancel_goals_before(stamp)`.
