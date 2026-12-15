# RbROS2

Ruby bindings (gem `rbros2`) for the ROS 2 C++ client library
[rclcpp](https://github.com/ros2/rclcpp). Reference distribution: ROS 2 Jazzy.

```ruby
require 'rbros2'

RbROS2.init([$PROGRAM_NAME, *ARGV])
node = RbROS2::Node.new('talker')
StringMsg = RbROS2::Message.load('std_msgs/msg/String')

publisher = node.create_publisher(StringMsg, 'chatter', 10)
subscription = node.create_subscription(StringMsg, 'chatter', 10) do |msg|
  node.logger.info("I heard: #{msg.data}")
end
timer = node.create_wall_timer(RbROS2::Duration.new(1)) do
  publisher.publish(StringMsg.new(data: 'Hello'))
end

RbROS2.spin(node) # Ctrl-C to stop
RbROS2.shutdown
```

## Examples

Runnable scripts in [examples/](examples) (after `source /opt/ros/jazzy/setup.bash`):

| Script | What it shows |
| --- | --- |
| `talker.rb` / `listener.rb` | publisher and subscription on `chatter` |
| `add_two_ints_server.rb` / `add_two_ints_client.rb` | service server and client (`example_interfaces`) |
| `parameters.rb` | declared parameter, validation callback, timer |
| `benchmark.rb` | message conversion, pub/sub and service round-trip rates |

```sh
ruby -Ilib examples/listener.rb &
ruby -Ilib examples/talker.rb 5
```

The API is frozen since 0.9.0 (see [ROADMAP.md](ROADMAP.md) for the names
changed in that release).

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
