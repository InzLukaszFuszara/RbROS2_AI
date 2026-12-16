---
title: Simulated time
summary: Drive the node's time from the /clock topic, as in a simulator, and react to backward time jumps.
---

In a simulation, time flows differently than on the wall clock: faster,
slower, it can stop or go back when the world is reset. A node with the
parameter `use_sim_time:=true` takes its time from the `/clock` topic, and
timers and `node.now` use that time.

## Code

A time simulator (10x speed-up, reset every 30 s of simulated time):

<!-- file: sim_clock.rb -->

A node aware of simulated time:

<!-- file: sim_aware.rb -->

## How it works

- Every node declares the `use_sim_time` parameter. When it is `true`, the
  node's `TimeSource` subscribes to `/clock` and sets the `ros_time` clock.
- `clock.wait_until_started(timeout)` waits for the first message on
  `/clock`; `ros_time_is_active?` tells whether the clock uses the topic time.
- `node.create_timer(period)` creates a timer on the node clock - with
  simulated time, 1 s of ROS time passes here in 0.1 s of real time.
  `create_wall_timer` always uses the monotonic clock.
- `clock.create_jump_callback(JumpThreshold.new(...), pre:, post:)` registers
  time jump callbacks. `min_backward` (negative) is the backward jump
  threshold, `min_forward` the forward one, `on_clock_change` enabling or
  disabling simulated time. `post` gets a `TimeJump` with `delta`. Keep the
  returned `JumpHandler`.

## Running it

```bash
ruby sim_clock.rb
```

In a second terminal:

```bash
ruby sim_aware.rb --ros-args -p use_sim_time:=true
```

```text
[INFO] [...] [sim_aware]: Simulated time active: true
[INFO] [...] [sim_aware]: ROS time: 1017.3 s
...
[WARN] [...] [sim_aware]: Time jumped by -29.9 s
[INFO] [...] [sim_aware]: ROS time: 1001.0 s
Ticks per real second: more than 3
```

Without `use_sim_time` the same program uses the system time - the timer
ticks once a second and no time jump happens:

```bash
ruby sim_aware.rb
```

```text
[INFO] [...] [sim_aware]: Simulated time active: false
...
Ticks per real second: less than 3
```
