---
title: Headers, time stamps and arrays
summary: Publish sensor_msgs/LaserScan with a header and a time stamp, and process the range array in a subscriber.
---

Sensor messages have a `std_msgs/Header` with a time stamp (`stamp`) and the
name of the coordinate frame (`frame_id`). Here we process a simulated laser
scanner.

## Code

A fake lidar:

<!-- file: scan_publisher.rb -->

A node looking for the nearest obstacle:

<!-- file: nearest_obstacle.rb -->

## How it works

- `header: { stamp: node.now.to_msg, frame_id: 'laser' }` - the header given
  as a `Hash`; `to_msg` converts `RbROS2::Time` to `builtin_interfaces/Time`.
- The `ranges` field (a `float32[]` array) is assigned a plain Ruby array and
  read back as one - `min`, `index` and `size` just work.
- `RbROS2::Time.from_msg(stamp)` converts the stamp back to `Time`, which
  lets us compute the message age.
- Sensor data uses the `SensorDataQoS` profile (best effort, small queue) -
  the same on both sides.

## Running it

```bash
ruby scan_publisher.rb
```

In a second terminal:

```bash
ruby nearest_obstacle.rb
```

```text
[INFO] [...] [nearest_obstacle]: Frame laser, 5 ranges, nearest 1.0 m at -90°, age OK
```
