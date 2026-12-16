---
title: Timers
summary: Run code periodically with a timer, cancel it and end the spin loop from a callback.
---

ROS 2 programs are event driven: instead of a `while` loop with `sleep` you
register callbacks, and the `spin` loop calls them when their time comes.

## Code

<!-- file: timers.rb -->

## How it works

- `create_wall_timer(period) { ... }` creates a timer on the monotonic clock.
  The period is `RbROS2::Duration.new(seconds, nanoseconds)` - 0.2 s here.
- `RbROS2.spin(node)` blocks the program and handles the node's callbacks
  while the context is active.
- The second timer (every 1 s) cancels itself (`stopper.cancel`), stops the
  fast timer and calls `RbROS2.shutdown`, which ends `spin`.
- `canceled?` tells whether the timer is canceled. A canceled timer can be
  restarted with `reset`.

> Keep the timer object in a variable. Once nothing refers to it, Ruby may
> free it, and the timer goes away with it.

## Running it

```bash
ruby timers.rb
```

```text
[INFO] [...] [timer_demo]: Tick 1
[INFO] [...] [timer_demo]: Tick 2
[INFO] [...] [timer_demo]: Tick 3
[INFO] [...] [timer_demo]: Tick 4
[INFO] [...] [timer_demo]: Stopped after 4 ticks
Fast timer canceled: true
```

The number of ticks may differ by one, depending on which timer starts first.
