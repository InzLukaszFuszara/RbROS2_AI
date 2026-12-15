---
title: Deferred service response
summary: Accept service requests immediately and answer later from another callback, without blocking the executor.
---

An ordinary service server has to answer inside its callback. When the
computation takes long or depends on other events, it is better to store the
request and answer later - `rclcpp` has deferred-response callbacks for this.

## Code

<!-- file: slow_service.rb -->

## How it works

- `create_service(..., defer_response: true)` - the block gets
  `(request_id, request)` and does **not** send a response.
- `request_id` (`RbROS2::RequestId`) identifies the request; its
  `sequence_number` grows with every request of a client.
- `service.send_response(request_id, response)` sends the response at any
  time - here from a timer, once a second.
- The executor is not blocked: while waiting it handles other requests and
  callbacks.

## Running it

```bash
ruby slow_service.rb
```

In a second terminal:

```bash
ros2 service call /slow_add example_interfaces/srv/AddTwoInts '{a: 7, b: 8}'
```

The response `sum=15` arrives after a moment, and the server logs:

```text
[INFO] [...] [slow_adder]: Accepted request 1: 7 + 8
[INFO] [...] [slow_adder]: Answered request 1
```
