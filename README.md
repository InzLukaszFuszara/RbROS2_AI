# RbROS2

Ruby bindings (gem `rbros2`) for the ROS 2 C++ client library
[rclcpp](https://github.com/ros2/rclcpp). Reference distribution: ROS 2 Jazzy.

```ruby
require 'rbros2'

RbROS2.init([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('talker')
node.logger.info("Hello from #{node.fully_qualified_name}")
RbROS2.shutdown
```

## Build and installation

- Linux: [BUILDING_LINUX.md](BUILDING_LINUX.md)
- Windows: [BUILDING_WINDOWS.md](BUILDING_WINDOWS.md)

- API coverage and milestones: [ROADMAP.md](ROADMAP.md)
- Project rules: [KNOWLEDGE.md](KNOWLEDGE.md)

## License

- Source code (`ext/`, `lib/`, `test/`, build files): GNU GPL v3.0 — [LICENSE](LICENSE).
- Documentation (`*.md`, rdoc comments' generated output): CC BY-SA 4.0 —
  [LICENSE-CC-BY-SA-4.0](LICENSE-CC-BY-SA-4.0).
- ROS 2 / `rclcpp` is a separate work licensed under Apache-2.0 (compatible with GPL-3.0).
