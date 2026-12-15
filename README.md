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

## Build

```bash
source /opt/ros/jazzy/setup.bash
bundle install
bundle exec rake        # rubocop + compile + test
bundle exec rake rdoc   # documentation in doc/
```

- API coverage and milestones: [ROADMAP.md](ROADMAP.md)
- Project rules: [KNOWLEDGE.md](KNOWLEDGE.md)
