---
title: Quality of service (QoS)
summary: Set a QoS profile with transient_local durability so that a late subscriber gets the last message.
---

A QoS (*Quality of Service*) profile describes how messages are delivered:
how many to buffer, whether delivery is guaranteed (`reliable` /
`best_effort`), whether the last messages are kept for new subscribers
(`transient_local` / `volatile`). Publisher and subscriber profiles must be
compatible.

## Code

The publisher publishes the map name **once**, at start-up:

<!-- file: map_publisher.rb -->

A subscriber started later:

<!-- file: late_subscriber.rb -->

## How it works

- `RbROS2::QoS.new(1)` is a "keep last 1" profile. The `reliable` and
  `transient_local` methods change the policies and return the same object,
  so they can be chained.
- With `transient_local` durability the publisher keeps the last message and
  sends it to every new subscriber that also uses `transient_local`.
- `actual_qos` returns the profile actually used by the middleware.
- The gem also has ready-made profiles: `SensorDataQoS`, `ServicesQoS`,
  `ParametersQoS`, `SystemDefaultsQoS`, `ClockQoS`, `BestAvailableQoS`.

## Running it

```bash
ruby map_publisher.rb
```

In a second terminal, even after a while:

```bash
ruby late_subscriber.rb
```

```text
[INFO] [...] [late_subscriber]: Subscribed to /map_name
[INFO] [...] [late_subscriber]: Map: floor 1
```

The `ros2` tool also has to ask for a compatible profile:

```bash
ros2 topic echo --once --qos-durability transient_local --qos-reliability reliable /map_name std_msgs/msg/String
```

> Check what happens when you replace `transient_local` with
> `durability_volatile` in `late_subscriber.rb`: the subscriber does not get
> the message sent before it started.
