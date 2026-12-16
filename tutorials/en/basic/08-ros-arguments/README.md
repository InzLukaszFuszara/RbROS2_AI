---
title: ROS arguments and remapping
summary: Pass command-line arguments to ROS 2 and change the node name, namespace and topic without touching the code.
---

ROS 2 programs accept arguments after `--ros-args`: remappings (`-r`),
parameters (`-p`), the logging level. To make them work, pass `ARGV` to the
initialization.

## Code

<!-- file: remapped_talker.rb -->

## How it works

- `RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])` initializes
  ROS 2 with the arguments and returns the array without ROS arguments. The
  first element is the program name, like `argv[0]` in C++.
- `args[1]` is the first ordinary argument - the number of messages to send.
- Remappings act on the names in the code:
  - `-r __node:=chatty` changes the node name,
  - `-r __ns:=/robot` moves the node to a namespace,
  - `-r chatter:=conversation` renames the topic.

## Running it

Without ROS arguments:

```bash
ruby remapped_talker.rb 2
```

```text
[INFO] [...] [talker]: Node /talker publishes on /chatter
Sent 2 messages
```

With remapping:

```bash
ruby remapped_talker.rb 4 --ros-args -r __node:=chatty -r __ns:=/robot -r chatter:=conversation
```

```text
[INFO] [...] [robot.chatty]: Node /robot/chatty publishes on /robot/conversation
Sent 4 messages
```

> `RbROS2.init([$PROGRAM_NAME, *ARGV])` also accepts the arguments, but it
> does not return the list without ROS arguments.
