---
title: ROS graph
summary: Read the list of nodes, topics with their types, and the number and profiles of publishers and subscribers from the ROS graph.
---

The ROS graph is all nodes and their connections visible on the network. A
node can browse it - that is how tools like `ros2 node list` or
`ros2 topic info` work.

## Code

<!-- file: graph_explorer.rb -->

## How it works

- `count_subscribers('status')` and `count_publishers('status')` count the
  endpoints of a topic. Nodes discover each other asynchronously, so the
  program waits in a loop with `RbROS2.sleep_for` until a subscriber appears
  together with the name of its node (DDS can announce an endpoint before the
  node that owns it; until then the name is `_NODE_NAME_UNKNOWN_`).
- `node_names` returns the full names of all nodes in the graph.
- `topic_names_and_types` returns a `Hash` topic name => array of types.
- `get_subscriptions_info_by_topic` returns details of each subscriber
  (`TopicEndpointInfo`): node name, namespace, type and QoS profile.

## Running it

```bash
ruby graph_explorer.rb
```

```text
[INFO] [...] [graph_explorer]: Waiting for a subscriber of /status...
```

Start a subscriber in a second terminal:

```bash
ros2 topic echo /status std_msgs/msg/String
```

The program prints the graph and exits:

```text
Publishers of /status: 1, subscribers: 1
Nodes: /_ros2cli_12345, /graph_explorer
Type of /status: std_msgs/msg/String
Subscriber: /_ros2cli_12345 (reliable)
```

The `ros2` tool's node name contains the process id, so yours will differ.
The QoS can also be `best_effort`: `ros2 topic echo` matches the publishers it
already sees (here a `reliable` one) and otherwise uses the `sensor_data`
profile, which is `best_effort`.
