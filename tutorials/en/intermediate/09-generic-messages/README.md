---
title: Generic and serialized messages
summary: Build a relay for topics of any type that forwards messages as CDR without deserializing them.
---

Tools like `ros2 bag` or network bridges do not know message types in
advance. A generic publisher and subscriber work on CDR bytes
(`SerializedMessage`), and you give the type as a string.

## Code

<!-- file: topic_relay.rb -->

## How it works

- `create_generic_subscription(topic, type, qos) { |serialized| ... }` - the
  block gets an `RbROS2::SerializedMessage` (CDR bytes); `size` is their count.
- `create_generic_publisher(topic, type, qos)` publishes those bytes without
  any conversion - so the relay is fast and works for every type.
- To look inside, `Message.load(type).deserialize(bytes)` turns the bytes into
  a message (`serialized.to_s` returns them as a `String`), and `inspect`
  shows its fields.
- Two subscriptions to the same topic in one node receive the same messages
  independently.

## Running it

```bash
ruby topic_relay.rb /in /out geometry_msgs/msg/Point
```

Publish on the input from a second terminal:

```bash
ros2 topic pub --rate 5 /in geometry_msgs/msg/Point '{x: 1.5, y: 2.0}'
```

```text
[INFO] [...] [topic_relay]: Relayed 28 bytes (1)
[INFO] [...] [topic_relay]: Peek: #<geometry_msgs/msg/Point x=1.5, y=2.0, z=0.0>
```

Check the output in a third:

```bash
ros2 topic echo --once /out geometry_msgs/msg/Point
```

```text
x: 1.5
y: 2.0
z: 0.0
---
```

28 bytes are a 4-byte CDR header and three `float64` numbers.
