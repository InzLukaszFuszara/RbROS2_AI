---
title: Callback groups and the multi-threaded executor
summary: Call a service synchronously from a timer callback and see how callback groups prevent a deadlock.
---

A common problem: in a callback (e.g. a timer's) you want to call a service
and **wait** for the response. If the client's response has to be handled by
the same executor that is stuck in the timer callback, it never arrives. The
solution is a `MultiThreadedExecutor` and splitting the callbacks into groups.

## Code

The service is provided by the server from the tutorial
[Service server](#/en/tutorial/basic/09-service-server) (copied into this
directory as `add_two_ints_server.rb`). The client calls it from a timer:

<!-- file: sync_call_in_callback.rb -->

## How it works

- `create_callback_group(:mutually_exclusive)` creates a group whose
  callbacks never run in parallel. A `:reentrant` group allows parallel runs.
- The timer and the client go to **different** groups with the `group:`
  argument.
- `MultiThreadedExecutor` runs callbacks from different groups in several
  threads, so while the timer callback waits in `future.wait_for`, another
  thread can process the client's response.
- `future.wait_for(timeout)` returns `:ready` or `:timeout`.

> Ruby code still runs in one thread at a time (GVL). Waiting (`wait_for`,
> `spin`) releases the GVL, and the response to a request without a block is
> handled by `rclcpp` itself, without Ruby code - that is why this works.
> Note: the gem runs Ruby callbacks from executor threads one after another,
> in a single "RbROS2 dispatcher" thread. A Ruby callback waiting for the
> result of **another Ruby callback** in the same process (e.g. a Ruby service
> server in the same node) may therefore wait until the timeout regardless of
> the groups. That is why the server runs in a separate process here.

## Running it

In the first terminal:

```bash
ruby add_two_ints_server.rb
```

In the second:

```bash
ruby sync_call_in_callback.rb
```

```text
[INFO] [...] [callback_groups_demo]: Executor threads: 4, service: /add_two_ints
[INFO] [...] [callback_groups_demo]: Call 1: ready -> 11
[INFO] [...] [callback_groups_demo]: Call 2: ready -> 12
[INFO] [...] [callback_groups_demo]: Call 3: ready -> 13
```

The number of threads depends on the number of CPU cores. Now put the client
into the timer's group:

```bash
ruby sync_call_in_callback.rb one-group
```

```text
[INFO] [...] [callback_groups_demo]: Call 1: timeout -> -
[INFO] [...] [callback_groups_demo]: Call 2: timeout -> -
[INFO] [...] [callback_groups_demo]: Call 3: timeout -> -
```

A mutually exclusive group does not let the response be handled while the
timer callback runs - each call ends with a timeout after 2 s.
