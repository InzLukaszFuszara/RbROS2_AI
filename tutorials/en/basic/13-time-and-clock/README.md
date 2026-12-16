---
title: Time and clock
summary: Compute with Duration and Time, read the time from the node clock and sleep on a ROS clock.
---

## Code

<!-- file: time.rb -->

## How it works

- `RbROS2::Duration.new(seconds, nanoseconds)` is a span of time. It supports
  `+`, `-`, `*` and comparisons; `seconds` returns a float, `nanoseconds` an
  integer.
- `node.now` returns an `RbROS2::Time` from the node clock (`node.clock`).
  The node clock is of type `ros_time`: normally it shows the system time,
  and in a simulation the time from the `/clock` topic (tutorial
  [Simulated time](#/en/tutorial/expert/04-simulated-time)).
- The difference of two `Time` values is a `Duration`.
- `clock.sleep_for(duration)` sleeps on the given clock; `RbROS2.sleep_for`
  sleeps on the system clock and wakes up when ROS 2 shuts down.
- `to_msg` converts the time to a `builtin_interfaces/msg/Time` message - for
  `header.stamp` fields.
- `RbROS2::Clock.new(:steady_time)` is a monotonic clock, good for measuring
  intervals.

## Running it

```bash
ruby time.rb
```

```text
Half a second: 0.5 s = 500000000 ns
Sum: 1.0 s, product: 1.5 s
Comparison: true
Node clock: ros_time
At least 0.5 s passed: true
builtin_interfaces/Time stamp: sec=true, nanosec<1e9: true
Monotonic clock: steady_time
```
