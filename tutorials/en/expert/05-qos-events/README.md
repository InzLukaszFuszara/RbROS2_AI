---
title: QoS events
summary: React to a missed message deadline and to incompatible publisher and subscriber QoS profiles.
---

QoS policies are not just settings but a contract. The middleware enforces
it and reports events: a missed deadline, lost liveliness, an incompatible
profile, lost messages. In safety-related systems this is the basis of
failure detection.

## Code

<!-- file: qos_events.rb -->

## How it works

- `QoS#deadline(Duration)` sets the maximum gap between messages. The
  publisher promises to keep it, the subscriber expects it.
- `SubscriptionOptions#event_callbacks=` and `PublisherOptions#event_callbacks=`
  take a `Hash` event => `Proc`. Events: `:deadline`, `:liveliness`,
  `:incompatible_qos`, `:incompatible_type`, `:matched`, and for
  subscriptions also `:message_lost`.
- The callback gets a `Hash` with the status, e.g. `total_count` and
  `total_count_change` for a deadline, or `last_policy_kind` for an
  incompatibility.
- Pass the options with the `options:` argument of `create_subscription` /
  `create_publisher`.
- A `best_effort` publisher cannot serve a `reliable` subscriber - that is an
  incompatibility of the `reliability` policy. The default `rclcpp` callbacks
  log it too (the warning `New subscription discovered...`).

## Running it

```bash
ruby qos_events.rb
```

```text
[ERROR] [...] [qos_events]: Incompatible QoS, policy: reliability
[WARN] [...] [qos_events]: New subscription discovered on topic '/heartbeat', requesting incompatible QoS. ...
[INFO] [...] [qos_events]: Heartbeat: 1
[WARN] [...] [qos_events]: Publisher missed its deadline (1)
[WARN] [...] [qos_events]: Deadline missed! total: 1
[WARN] [...] [qos_events]: Publisher missed its deadline (2)
[WARN] [...] [qos_events]: Deadline missed! total: 2
...
```

Messages come once a second and the deadline is 300 ms - between heartbeats
the event fires several times.

> Check two profiles for compatibility before creating the entities:
> `RbROS2.qos_check_compatible(publisher_profile, subscriber_profile)`.
