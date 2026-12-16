---
title: YAML parameter file
summary: Load node parameters from a YAML file, declare parameter groups and read the file in code.
---

With many parameters it is more convenient to keep them in a YAML file than
to pass them on the command line. The same format is read by `ros2 run`,
launch files and `ros2 param load`.

## Code

The parameter file - the top-level key is the full node name:

<!-- file: robot.yaml -->

The node:

<!-- file: drive.rb -->

Reading the file in code:

<!-- file: inspect_yaml.rb -->

## How it works

- `declare_parameters('wheels', { 'count' => 2, ... })` declares the
  parameters `wheels.count` and `wheels.radius` - nested YAML keys are joined
  with a dot.
- `get_parameters('wheels')` with a prefix returns a `Hash` name => value
  (without the prefix).
- `--ros-args --params-file robot.yaml` overrides the default values with the
  values from the file for matching nodes (the key `/drive`, or `/**` for all).
- `RbROS2.parameter_map_from_yaml_file(file)` returns a `Hash`
  node => array of `Parameter`, without creating a node.

## Running it

Without the file:

```bash
ruby drive.rb
```

```text
Wheels: 2 x 0.05 m
Speed: 0.5 m/s, name: robot
```

With the file:

```bash
ruby drive.rb --ros-args --params-file robot.yaml
```

```text
Wheels: 4 x 0.08 m
Speed: 1.5 m/s, name: rover
```

Reading the file:

```bash
ruby inspect_yaml.rb
```

```text
/drive: max_speed=1.5, name=rover, wheels.count=4, wheels.radius=0.08
```

> Save the parameters of a running node to a file with
> `ros2 param dump /drive > drive.yaml`.
