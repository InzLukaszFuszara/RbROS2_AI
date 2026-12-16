---
title: Publisher (talker)
summary: Publish messages on the chatter topic and watch them with ros2 topic echo.
---

Topics are channels on which nodes exchange messages. A publisher sends
messages, and any number of subscribers receive them.

## Code

<!-- file: talker.rb -->

## How it works

- `create_publisher(StringMsg, 'chatter', 10)` creates a publisher for the
  `chatter` topic. `10` is the queue depth (the "keep last 10" QoS profile).
- Every 0.5 s a timer creates a message and sends it with `publish`.
- `RbROS2.spin` runs until Ctrl-C. The `rclcpp` signal handler then shuts the
  context down and Ruby raises `Interrupt`, which we rescue to end the
  program without an error message.

## Running it

In the first terminal:

```bash
ruby talker.rb
```

In a second terminal (also after `source /opt/ros/jazzy/setup.bash`):

```bash
ros2 topic echo --once /chatter std_msgs/msg/String
```

```text
data: 'Hello World: 3'
---
```

Go back to the first terminal and stop the publisher with Ctrl-C.

> Other useful commands: `ros2 topic list`, `ros2 topic info /chatter`,
> `ros2 topic hz /chatter`.
