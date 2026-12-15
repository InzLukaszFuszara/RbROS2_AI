---
title: Component container
summary: Run a component container that loads a C++ component and a component written in Ruby into one process.
---

Components (`rclcpp_components`) are nodes loaded at run time into a shared
process - a container. This saves resources and enables intra-process
communication. A container from `rbros2` loads both C++ components (from the
ament index) and Ruby node classes.

This tutorial needs the package with sample C++ components:

```bash
sudo apt install ros-jazzy-composition
```

## Code

<!-- file: container.rb -->

## How it works

- `RbROS2::Components::ComponentManager` is the node `/ComponentManager` with
  the services `~/_container/load_node`, `unload_node` and `list_nodes`, used
  by `ros2 component`.
- A Ruby component is a subclass of `RbROS2::Node` with an
  `initialize(options)` constructor that gets the `NodeOptions` (names,
  remappings, parameters from the load request).
- The overridden methods decide where components come from:
  - `get_component_resources(package)` returns a list of `[class_name, path]`;
    for unknown packages `super` looks in the ament index (C++ components);
  - `create_component_factory(resource)` returns a factory -
    `NodeFactoryTemplate.new(Echo)` for a Ruby class or `super` for C++.
- The container's executor handles all components. `ComponentManagerIsolated`
  gives each component its own executor and thread.

## Running it

```bash
ruby container.rb
```

Load the Ruby and the C++ component from a second terminal:

```bash
ros2 component load /ComponentManager ruby_tutorial ruby_tutorial::Echo
ros2 component load /ComponentManager composition composition::Talker
```

```text
Loaded component 1 into '/ComponentManager' container node as '/echo'
Loaded component 2 into '/ComponentManager' container node as '/talker'
```

The C++ Talker publishes on `/chatter`, and the Ruby Echo receives it in the
same process and publishes it in capital letters:

```bash
ros2 topic echo --once /echo std_msgs/msg/String
ros2 component list
ros2 component unload /ComponentManager 2
```

```text
data: 'HELLO WORLD: 3'
---
/ComponentManager
  1  /echo
  2  /talker
Unloaded component 2 from '/ComponentManager' container node
```
