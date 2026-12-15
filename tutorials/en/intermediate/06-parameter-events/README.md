---
title: Parameter events
summary: Watch parameter changes of other nodes with ParameterEventHandler.
---

Every parameter change is published on the `/parameter_events` topic.
`ParameterEventHandler` subscribes to it and calls callbacks for the
parameters you care about - in other nodes too.

## Code

The watched node is `speed_limiter.rb` from the tutorial
[Changing parameters at run time](#/en/tutorial/basic/12-changing-parameters)
(copied into this directory). The watcher:

<!-- file: param_watcher.rb -->

## How it works

- `RbROS2::ParameterEventHandler.new(node)` creates the event handler.
- `add_parameter_callback(name, node)` calls the block with an
  `RbROS2::Parameter` when that parameter of that node changes.
- `add_parameter_event_callback` gets every event
  (`rcl_interfaces/msg/ParameterEvent`); the helper
  `ParameterEventHandler.get_parameters_from_event` extracts the new and
  changed parameters from it.
- Both methods return handles that must be kept and unregistered at the end
  (`remove_parameter_callback`, `remove_parameter_event_callback`).

## Running it

In two terminals:

```bash
ruby speed_limiter.rb
```

```bash
ruby param_watcher.rb
```

Change the parameter in a third:

```bash
ros2 param set /speed_limiter max_speed 3.0
```

The watcher prints:

```text
[INFO] [...] [param_watcher]: Node /speed_limiter changed max_speed to 3.0
[INFO] [...] [param_watcher]: Event from /speed_limiter: max_speed
```
