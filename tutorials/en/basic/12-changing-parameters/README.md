---
title: Changing parameters at run time
summary: Validate parameter changes sent by ros2 param set and react to accepted values.
---

Parameters can be changed in a running node. The node decides whether to
accept a change - a validation callback can reject it with a reason.

## Code

<!-- file: speed_limiter.rb -->

## How it works

- `add_on_set_parameters_callback` registers the validation. The block gets
  the array of parameters being changed and returns the result
  (`SetParametersResult`) as a `Hash`: `{ successful: true }` or
  `{ successful: false, reason: '...' }`.
- `add_post_set_parameters_callback` runs after the changes are accepted -
  the right place to react (e.g. to change a limit in a controller).
- Both methods return a handle. **Keep it** - as in `rclcpp`, dropping the
  handle unregisters the callback. At the end of the program we unregister
  the callbacks explicitly.

## Running it

In the first terminal:

```bash
ruby speed_limiter.rb
```

In a second terminal set a valid value:

```bash
ros2 param set /speed_limiter max_speed 2.5
```

```text
Set parameter successful
```

The node logs `New value of max_speed = 2.5`. Now a value out of range:

```bash
ros2 param set /speed_limiter max_speed 9.0
```

```text
Setting parameter failed: max_speed must be within 0..5
```

The value did not change:

```bash
ros2 param get /speed_limiter max_speed
```

```text
Double value is: 2.5
```
