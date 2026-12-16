---
title: Subscriber (listener)
summary: Receive messages from a topic in a Ruby block and end the program after three messages.
---

## Code

<!-- file: listener.rb -->

## How it works

- `create_subscription(StringMsg, 'chatter', 10) { |message| ... }` - the
  block is the callback called for every received message.
- Callbacks run inside `RbROS2.spin`, in the thread that called it.
- After the third message the callback calls `RbROS2.shutdown`, so `spin`
  returns and the program prints a summary.
- `subscription.topic_name` returns the full topic name (`/chatter`).

## Running it

In the first terminal:

```bash
ruby listener.rb
```

In a second terminal publish messages 5 times per second:

```bash
ros2 topic pub --rate 5 /chatter std_msgs/msg/String '{data: Hello}'
```

```text
[INFO] [...] [listener]: Listening on /chatter
[INFO] [...] [listener]: I heard: [Hello]
[INFO] [...] [listener]: I heard: [Hello]
[INFO] [...] [listener]: I heard: [Hello]
Received 3 messages
```

Instead of `ros2 topic pub` you can run `talker.rb` from the previous tutorial.
