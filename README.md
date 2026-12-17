# RbROS2

Ruby bindings for ROS 2 built on [rclcpp](https://github.com/ros2/rclcpp)
(gem `rbros2`). Write ROS 2 nodes in idiomatic Ruby: publishers,
subscriptions, services, actions, parameters, timers, executors, lifecycle
nodes and components. Native C++ extension tested on Linux x86_64/ARM64 and
Windows (MSVC), Ruby 3.2–4.0. Reference distribution: ROS 2 Jazzy.

Tutorials (English and Polish): <https://inzlukaszfuszara.github.io/RbROS2_AI/>.

Version 1.0 covers the whole public `rclcpp` API, version 1.1 adds
`rclcpp_action` (action servers and clients), version 1.2 adds
`rclcpp_lifecycle` (managed nodes) and version 1.3 adds `rclcpp_components`
(component containers): every row of the mapping
tables in [ROADMAP.md](ROADMAP.md) is implemented or marked as not applicable
to Ruby. Changes between releases: [CHANGELOG.md](CHANGELOG.md).

## Compatibility

| | Supported and tested in CI |
| --- | --- |
| Ruby | 3.2, 3.4, 4.0 (`required_ruby_version`: `>= 3.2, < 4.1`) |
| ROS 2 | Jazzy (`rclcpp`, `rclcpp_action`, `rclcpp_lifecycle`, `rclcpp_components`) |
| Linux | `x86_64-linux` and `aarch64-linux` (ARM64): Ubuntu 24.04, GCC ([linux.yml](.github/workflows/linux.yml)) |
| Windows | x64, Ruby mswin (`x64-mswin64`) with MSVC from Visual Studio 2022 17.10+ and the ROS 2 Jazzy binaries ([windows-wine.yml](.github/workflows/windows-wine.yml), [windows.yml](.github/workflows/windows.yml)) |

The gem ships as source and compiles its C++17 extension during
installation, so one package serves every platform. RubyInstaller (MinGW)
Ruby on Windows is not supported (the extension stops with a message); macOS
is not tested.

## Installation

ROS 2 Jazzy must be installed and its setup script sourced, because the native
extension is compiled against `rclcpp` during installation:

```sh
source /opt/ros/jazzy/setup.bash
gem install rbros2
```

With Bundler: `gem 'rbros2', '~> 1.3'`. Detailed guides (including building
from source) are listed under [Build and installation](#build-and-installation).

## Usage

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

Actions (`rclcpp_action`):

```ruby
Fibonacci = RbROS2::ActionDefinition.load('example_interfaces/action/Fibonacci')
client = RbROS2::Action.create_client(node, Fibonacci, 'fibonacci')
client.wait_for_action_server
goal = client.async_send_goal(Fibonacci::Goal.new(order: 5))
RbROS2.spin_until_future_complete(node, goal)
result = client.async_get_result(goal.get)
RbROS2.spin_until_future_complete(node, result)
result.get.result.sequence # => [0, 1, 1, 2, 3, 5]
```

Managed nodes (`rclcpp_lifecycle`):

```ruby
class Talker < RbROS2::Lifecycle::LifecycleNode
  def on_configure(_previous_state)
    @publisher = create_publisher(StringMsg, 'lifecycle_chatter', 10)
    :success
  end
end

talker = Talker.new('lc_talker')
talker.configure
talker.activate # activates the LifecyclePublisher; or: ros2 lifecycle set /lc_talker activate
```

Component containers (`rclcpp_components`) load C++ components and Ruby nodes
(`ros2 component load`):

```ruby
class Talker < RbROS2::Node
  def initialize(options) # components take the NodeOptions only
    super('talker', options: options)
  end
end

class Container < RbROS2::Components::ComponentManager
  def get_component_resources(package_name, resource_index = 'rclcpp_components')
    package_name == 'my_ruby_pkg' ? [['my_ruby_pkg::Talker', '']] : super
  end

  def create_component_factory(resource)
    resource.first == 'my_ruby_pkg::Talker' ? RbROS2::Components::NodeFactoryTemplate.new(Talker) : super
  end
end

executor = RbROS2::Executors::SingleThreadedExecutor.new
executor.add_node(manager = Container.new(executor))
executor.spin # ros2 component load /ComponentManager composition composition::Listener
```

## Examples

Runnable scripts in [examples/](examples) (after `source /opt/ros/jazzy/setup.bash`):

| Script | What it shows |
| --- | --- |
| `talker.rb` / `listener.rb` | publisher and subscription on `chatter` |
| `add_two_ints_server.rb` / `add_two_ints_client.rb` | service server and client (`example_interfaces`) |
| `action_server.rb` / `action_client.rb` | Fibonacci action server and client with feedback (`example_interfaces`) |
| `lifecycle_talker.rb` | managed node publishing only while active (drive it with `ros2 lifecycle set`) |
| `component_container.rb` | component container (`--mt`, `--isolated`) loading C++ and Ruby components with `ros2 component load` |
| `parameters.rb` | declared parameter, validation callback, timer |
| `benchmark.rb` | message conversion (also a 64 KiB message), pub/sub, service and action round-trip rates (`rake benchmark`) |

```sh
ruby -Ilib examples/listener.rb &
ruby -Ilib examples/talker.rb 5
```

The public API is stable since 1.0.0 and follows
[Semantic Versioning](https://semver.org/): breaking changes only in a new
major version. The last renames happened in 0.9.0 (see
[CHANGELOG.md](CHANGELOG.md)).

## Tutorials

35 tutorials in English and Polish (20 basic, 10 intermediate, 5 expert) with
a React + Bootstrap website and Cucumber tests that run every tutorial against
ROS 2 Jazzy: [tutorials/README.md](tutorials/README.md). Website:
<https://inzlukaszfuszara.github.io/RbROS2_AI/>.

```sh
cd tutorials/site && npm install && npm run dev   # website
bundle exec cucumber                              # tutorial tests
```

## Build and installation

- Linux (Ubuntu 24.04, Bazzite), including the tutorial Cucumber tests: [BUILDING_LINUX.md](BUILDING_LINUX.md)
- Windows version (Ruby mswin + MSVC), built and tested on Linux with Wine: [BUILDING_WINE.md](BUILDING_WINE.md)

- API coverage and milestones: [ROADMAP.md](ROADMAP.md)
- Project rules: [KNOWLEDGE.md](KNOWLEDGE.md)

## License

- Source code (`ext/`, `lib/`, `test/`, build files): GNU GPL v3.0 — [LICENSE](LICENSE).
- Documentation (`*.md`, rdoc comments' generated output): CC BY-SA 4.0 —
  [LICENSE-CC-BY-SA-4.0](LICENSE-CC-BY-SA-4.0).
- ROS 2 / `rclcpp` is a separate work licensed under Apache-2.0 (compatible with GPL-3.0).
- `ext/rbros2/generic_client_compat.{hpp,cpp}` are a copy of `rclcpp_action` sources
  (Copyright 2025 Sony Group Corporation) under Apache-2.0 —
  [LICENSE-APACHE-2.0](LICENSE-APACHE-2.0).
