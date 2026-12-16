---
title: Namespaces
summary: See how a node expands relative, absolute and private names and how sub-nodes work.
---

Topic and service names can be relative, absolute or private. This lets you
run the same program for several robots by changing only the namespace.

## Code

<!-- file: names.rb -->

## How it works

| Name in code | Kind | Result for the node `/robot1/arm_controller` |
| --- | --- | --- |
| `status` | relative | `/robot1/status` |
| `/diagnostics` | absolute | `/diagnostics` |
| `~/debug` | private | `/robot1/arm_controller/debug` |

- `create_sub_node('gripper')` creates a sub-node: the same ROS node, but
  relative names go to the extra namespace `gripper`.
- `node_base_interface.resolve_topic_or_service_name(name, is_service)`
  expands a name without creating a publisher.

## Running it

```bash
ruby names.rb
```

```text
Relative: status       -> /robot1/status
Absolute: /diagnostics -> /diagnostics
Private:  ~/debug      -> /robot1/arm_controller/debug
Sub-node: gripper -> /robot1/gripper/state
Expanded service name: /robot1/reset
```

The same program in another namespace:

```bash
ruby names.rb --ros-args -r __ns:=/robot2
```

```text
Relative: status       -> /robot2/status
...
```

The `__ns` remapping replaces the namespace given in the code.
