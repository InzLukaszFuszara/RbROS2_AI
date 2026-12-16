---
title: Service server
summary: Provide the AddTwoInts service that answers requests, and call it from the terminal.
---

A service is a request-response call: a client sends a request, the server
handles it and sends a response back. The service type
`example_interfaces/srv/AddTwoInts` has a request with fields `a`, `b` and a
response with the field `sum`.

## Code

<!-- file: add_two_ints_server.rb -->

## How it works

- `create_service(type, name) { |request, response| ... }` creates a server.
  The type can be given as a name (as here) or as a class from
  `RbROS2::ServiceDefinition.load`.
- The block gets the request and an empty response. You fill the response,
  and the gem sends it when the block returns.
- The server handles requests inside `RbROS2.spin`.

## Running it

In the first terminal:

```bash
ruby add_two_ints_server.rb
```

In a second terminal:

```bash
ros2 service call /add_two_ints example_interfaces/srv/AddTwoInts '{a: 2, b: 40}'
```

```text
requester: making request: example_interfaces.srv.AddTwoInts_Request(a=2, b=40)

response:
example_interfaces.srv.AddTwoInts_Response(sum=42)
```

The server logs: `Request: a=2 b=40, sum=42`.

> `ros2 service list` shows the services, and `ros2 service type /add_two_ints`
> the service type.
