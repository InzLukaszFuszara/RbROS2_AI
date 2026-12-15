---
title: Multiple nodes in one process
summary: Add two nodes to one executor - a sensor and a monitor communicate within the process.
---

A program can contain many nodes. One executor - the object that waits for
events and calls callbacks - handles all of them.

## Code

<!-- file: two_nodes.rb -->

## How it works

- `RbROS2::Executors::SingleThreadedExecutor` runs callbacks one after
  another, in the thread that called `spin`.
- `add_node` adds a node to the executor. The executor holds nodes weakly
  (as in `rclcpp`), so keep the nodes in variables.
- `executor.spin` runs until ROS 2 shuts down.
- Nodes in one process communicate through the middleware just like nodes in
  different processes - the node code does not depend on where it runs.

Available executors: `SingleThreadedExecutor`, `MultiThreadedExecutor`,
`StaticSingleThreadedExecutor` and `EventsExecutor`.

## Running it

```bash
ruby two_nodes.rb
```

```text
[INFO] [...] [monitor]: Temperature: 21.5 °C
[INFO] [...] [monitor]: Temperature: 22.0 °C
[INFO] [...] [monitor]: Temperature: 23.5 °C
Average: 22.33 °C from /temperature
```
