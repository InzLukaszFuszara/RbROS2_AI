---
title: Messages
summary: Load message types at run time, create and compare messages and serialize them to CDR.
---

In C++ message types are generated when a package is compiled. In `rbros2`
you load them while the program runs, by type name - this works for every
message package installed in the ROS 2 environment.

## Code

<!-- file: messages.rb -->

## How it works

- `RbROS2::Message.load('geometry_msgs/msg/Twist')` returns a Ruby class for
  the type. Assign it to a constant and use it like any other class.
- Fields have default values from the `.msg` definition (`0.0` here). You
  read and change them like attributes: `twist.linear.x = 0.5`.
- The constructor takes keyword arguments; nested messages can be given as a
  `Hash`, and array elements as a `Hash` or as message objects.
- `==` compares field values, `to_h` converts a message to a `Hash`.
- `fields` describes the fields of the type (name, type, array or not).
- `serialize` returns CDR bytes (the wire format), and `deserialize` rebuilds
  the message from them.

## Running it

```bash
ruby messages.rb
```

```text
Default: 0.0
Speed: 0.5 m/s, turn: 1.2 rad/s
Equal: true
Hash: linear, angular -> x=0.5
Vertices: 3
Point fields: x, y, z
CDR: 52 bytes
Equal after deserialization: true
```

This script does not call `RbROS2.init` - messages alone do not need a
ROS 2 context.

> You can check a type's name and fields with
> `ros2 interface show geometry_msgs/msg/Twist`.
