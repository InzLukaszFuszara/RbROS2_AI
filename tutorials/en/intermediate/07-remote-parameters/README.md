---
title: Parameters of another node
summary: Read, change and list the parameters of a remote node with SyncParametersClient.
---

Every node provides parameter services (`get_parameters`, `set_parameters`,
`list_parameters`...). A parameter client calls them for you - this is also
how `ros2 param` works.

## Code

A node with the robot configuration:

<!-- file: robot_config.rb -->

The configurator:

<!-- file: configurator.rb -->

## How it works

- `RbROS2::SyncParametersClient.new(node, '/robot_config')` - a parameter
  client for the node `/robot_config`. The synchronous version spins its own
  executor and waits for the response (at most `timeout`).
- `get_parameters(names, timeout)` returns an array of `RbROS2::Parameter`;
  `type` is the type (`:string`, `:double`, `:string_array`...).
- `set_parameters(list, timeout)` returns a result for each parameter.
- `list_parameters(prefixes, depth, timeout)` returns names; depth `1` skips
  nested parameters (with a dot in the name).
- The asynchronous version, `AsyncParametersClient`, returns `Future`
  objects and takes blocks - handy inside callbacks.

## Running it

```bash
ruby robot_config.rb
```

In a second terminal:

```bash
ruby configurator.rb
```

```text
robot_name = "r2" (string)
wheel_radius = 0.05 (double)
sensors = ["lidar", "camera"] (string_array)
Changes successful: [true, true]
Parameters of the remote node: robot_name, sensors, start_type_description_service, use_sim_time, wheel_radius
New radius: 0.07
```

The change is also visible from the terminal:

```bash
ros2 param get /robot_config robot_name
```

```text
String value is: r3
```
