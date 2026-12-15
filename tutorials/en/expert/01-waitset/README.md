---
title: Wait set
summary: Wait for messages and a guard condition yourself with a WaitSet, without an executor - with full control over the program loop.
---

An executor hides the waiting mechanism from you. A `WaitSet` (the
counterpart of `rclcpp::WaitSet`) lets you decide what you wait for and in
which order you handle events - useful in real-time loops and when
integrating with other event loops.

## Code

<!-- file: wait_set_loop.rb -->

## How it works

- `RbROS2::WaitSet.new(subscriptions: [...], guard_conditions: [...])` creates
  the set. There are also `timers:`, `clients:`, `services:` and
  `waitables:`, and the set can be changed with `add_*` / `remove_*`.
- `wait(timeout)` returns a `WaitResult`; `kind` is `:ready`, `:timeout` or
  `:empty`.
- `next_ready_subscription` returns a ready subscription (or `nil`), and
  `subscription.take` a pair `[message, MessageInfo]` or `nil`. The block
  given when creating the subscription is not called then.
- `GuardCondition` is a manually triggered event. `trigger` can be called
  from any thread - this is how another thread wakes the loop up.
- A `wait` result is valid until the next `wait` (as in `rclcpp`, which
  allows one `WaitResult` at a time).

> `ThreadSafeWaitSet` is the version that is safe when the set is changed
> from several threads.

## Running it

```bash
ruby wait_set_loop.rb
```

In a second terminal:

```bash
ros2 topic pub --rate 2 /commands std_msgs/msg/String '{data: forward}'
```

```text
[INFO] [...] [wait_set_loop]: Waiting for events
[INFO] [...] [wait_set_loop]: Command: forward (seq 1)
[INFO] [...] [wait_set_loop]: Command: forward (seq 2)
[WARN] [...] [wait_set_loop]: Alarm from another thread!
Received commands: forward
```

If you start publishing later, you will also see `Quiet (timeout)` - the
loop never blocks forever.
