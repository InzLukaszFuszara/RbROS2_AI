---
title: Logging
summary: Logging levels, a child logger and the rclcpp macro variants - _once, _skipfirst, _throttle.
---

## Code

<!-- file: logging.rb -->

## How it works

- The logger has `debug`, `info`, `warn`, `error` and `fatal` methods - like
  the `RCLCPP_DEBUG` ... `RCLCPP_FATAL` macros.
- The default level is `INFO`, so the first `debug` message is not shown.
  `logger.level = :debug` lowers the threshold, and `effective_level` returns
  the level actually in force.
- `get_child('motor')` creates the child logger `logging_demo.motor` - handy
  for labelling subsystems of a node.
- The macro variants work as in C++, and their state is kept separately for
  each place in the code:
  - `info_once` - only on the first call,
  - `warn_skipfirst` - all calls except the first,
  - `info_throttle(clock, ms, text)` - at most once every `ms` milliseconds.

## Running it

```bash
ruby logging.rb
```

The script passes `ARGV` to `RbROS2.init`, so you can also set the level from
the command line without changing the code - then the first `debug` message
shows up too:

```bash
ruby logging.rb --ros-args --log-level debug
```

More about `--ros-args` in the tutorial
[ROS arguments and remapping](#/en/tutorial/basic/08-ros-arguments).
