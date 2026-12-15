---
title: First script
summary: Install the gem, load it in Ruby and learn the ROS 2 life cycle - init, ok?, shutdown.
---

## Preparation

The `rbros2` gem compiles a native extension against `rclcpp`, so you need
ROS 2 Jazzy with its environment sourced before installing it:

```bash
sudo apt install ros-jazzy-ros-base ros-jazzy-example-interfaces
source /opt/ros/jazzy/setup.bash
gem install rbros2
```

Run `source /opt/ros/jazzy/setup.bash` in every new terminal where you start
ROS 2 programs (or add it to `~/.bashrc`).

## Code

<!-- file: hello.rb -->

## How it works

- `require 'rbros2'` loads the gem; `RbROS2::VERSION` is its version.
- `RbROS2.init` initializes the ROS 2 client library (`rclcpp::init`).
  Every ROS 2 program starts with initialization.
- `RbROS2.ok?` tells whether the ROS 2 context is active. Program loops
  usually run while it returns `true`.
- `RbROS2.shutdown` shuts the context down; afterwards `ok?` returns `false`.

## Running it

```bash
ruby hello.rb
```

You will see the gem version and the context state before and after shutdown:

```text
rbros2 1.3.0
ROS 2 running: true
After shutdown: false
```

> If `require 'rbros2'` fails, check that `source /opt/ros/jazzy/setup.bash`
> was run in this terminal.
