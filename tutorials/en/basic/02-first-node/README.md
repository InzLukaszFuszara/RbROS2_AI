---
title: First node
summary: Create a ROS 2 node in a namespace, read its names and log your first message.
---

A node is the basic unit of a ROS 2 program: it has a name and can publish
and subscribe to topics, provide services and parameters.

## Code

<!-- file: my_node.rb -->

## How it works

- `RbROS2::Node.new('my_node', 'demo')` creates the node `my_node` in the
  namespace `/demo`. The second argument is optional - without it the node
  lives in `/`.
- `name`, `namespace` and `fully_qualified_name` correspond to
  `get_name()`, `get_namespace()` and `get_fully_qualified_name()` in
  `rclcpp`. Getters in the gem have no `get_` prefix, following Ruby
  conventions.
- `node.logger` returns the node's logger. Messages go to the console and to
  the `/rosout` topic, with the logger name in square brackets.

## Running it

```bash
ruby my_node.rb
```

```text
Name: my_node
Namespace: /demo
Fully qualified name: /demo/my_node
[INFO] [1765843200.123456789] [demo.my_node]: Node ready
```

Note that the logger name is `demo.my_node` - the namespace and the node
name joined with a dot.
