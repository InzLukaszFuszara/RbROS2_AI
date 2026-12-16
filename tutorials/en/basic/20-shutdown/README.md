---
title: Shutting down cleanly
summary: End the spin loop from the code or with Ctrl-C and clean up resources in an ensure block.
---

A ROS 2 program ends in one of two ways: it calls `RbROS2.shutdown` itself,
or the user presses Ctrl-C. In both cases it is worth cleaning up.

## Code

<!-- file: graceful.rb -->

## How it works

- `RbROS2.on_shutdown { ... }` registers a callback called when the ROS 2
  context shuts down (`rclcpp::on_shutdown`).
- When the timer calls `RbROS2.shutdown`, `spin` returns normally.
- Ctrl-C (SIGINT) is handled by `rclcpp`: it shuts the context down, and
  `spin` raises `Interrupt` in Ruby. We rescue it so that the program ends
  without an error message and with exit code 0.
- The `ensure` block runs in both cases - the best place to clean up.
  `RbROS2.shutdown if RbROS2.ok?` shuts ROS 2 down only if it is still
  running.

> On Ctrl-C `rclcpp` calls the shutdown callbacks from its own signal
> handling thread. The gem (since version 1.3.2) waits for them before the
> program ends, so the callback's message may appear before or after the
> messages from `rescue` and `ensure`.

## Running it

A program that stops by itself after three steps:

```bash
ruby graceful.rb 3
```

```text
[INFO] [...] [graceful]: Working... (1)
[INFO] [...] [graceful]: Working... (2)
[INFO] [...] [graceful]: Working... (3)
Shutdown callback: context shut down
Cleaning up: canceling the timer
Done, ok? = false
```

A program interrupted with Ctrl-C:

```bash
ruby graceful.rb
# press Ctrl-C after a few messages
```

```text
[INFO] [...] [graceful]: Working... (2)
^C[INFO] [...] [rclcpp]: signal_handler(SIGINT/SIGTERM)
Shutdown callback: context shut down
Got Ctrl-C
Cleaning up: canceling the timer
Done, ok? = false
```
