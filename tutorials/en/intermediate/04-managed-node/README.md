---
title: Managed node (lifecycle)
summary: Create a node with a life cycle that publishes only while active, and control it with the ros2 lifecycle tool.
---

A managed (lifecycle) node goes through the states `unconfigured` →
`inactive` → `active` (and back), and an external supervisor decides when to
configure and activate it. This makes the system start up in a predictable
order.

## Code

<!-- file: managed_camera.rb -->

## How it works

- The class inherits from `RbROS2::Lifecycle::LifecycleNode` and overrides the
  transition methods: `on_configure`, `on_activate`, `on_deactivate`,
  `on_cleanup`, `on_shutdown` (and `on_error`). Each returns `:success`,
  `:failure` or `:error`.
- `create_publisher` in a managed node returns a `LifecyclePublisher`, which
  publishes only after activation. `super` in `on_activate`/`on_deactivate`
  activates and deactivates all such publishers.
- `activated?` lets you skip building messages that would not be sent anyway.
- The node provides the services `/camera/change_state`, `/camera/get_state`
  and so on, used by the `ros2 lifecycle` tool. You can also trigger the
  transitions from code: `node.configure`, `node.activate`, `node.deactivate`...

## Running it

```bash
ruby managed_camera.rb
```

```text
[INFO] [...] [camera]: Initial state: unconfigured
```

In a second terminal, take the node through its life cycle:

```bash
ros2 lifecycle get /camera          # unconfigured [1]
ros2 lifecycle set /camera configure
ros2 lifecycle set /camera activate
ros2 topic echo --once /frames std_msgs/msg/String
ros2 lifecycle set /camera deactivate
ros2 lifecycle set /camera cleanup
ros2 lifecycle get /camera          # unconfigured [1]
```

Each `set` answers `Transitioning successful`, and `topic echo` shows e.g.
`data: frame 4`. `ros2 lifecycle list /camera` lists the transitions allowed
from the current state.
