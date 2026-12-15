---
title: Service client
summary: Call a service from your own program - wait for the server, send a request and receive the response.
---

## Code

The server from the previous tutorial is copied into this directory
(`add_two_ints_server.rb`). The client:

<!-- file: add_two_ints_client.rb -->

## How it works

- `RbROS2::ServiceDefinition.load(...)` loads the service type; the request
  and response classes are `AddTwoInts::Request` and `AddTwoInts::Response`.
- `wait_for_service(Duration.new(1))` waits up to a second for the server and
  returns `true` or `false`. The `until` loop therefore waits as long as
  needed, reporting it every second.
- `async_send_request` sends the request and immediately returns a `Future`.
- `RbROS2.spin_until_future_complete(node, future, timeout)` spins the node
  until the response arrives (`:success`), the time runs out (`:timeout`) or
  ROS 2 shuts down (`:interrupted`).
- `future.get` returns the response.

## Running it

Start the client first - it waits for the server:

```bash
ruby add_two_ints_client.rb 20 22
```

```text
[INFO] [...] [add_two_ints_client]: Service not available, waiting again...
```

Start the server in a second terminal:

```bash
ruby add_two_ints_server.rb
```

The client gets the response and exits:

```text
[INFO] [...] [add_two_ints_client]: 20 + 22 = 42
```

> Instead of waiting on the `Future`, you can pass a block:
> `client.async_send_request(request) { |future| ... }` - it is called in the
> `spin` loop when the response arrives.
