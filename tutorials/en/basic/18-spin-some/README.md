---
title: Your own loop - spin_some and spin_once
summary: Handle callbacks in your program's own loop instead of handing control to a blocking spin.
---

`RbROS2.spin` takes control until the end of the program. Sometimes you have
your own loop (a game, control or user interface loop) and only want to
handle the pending ROS callbacks every now and then.

## Code

<!-- file: manual_loop.rb -->

## How it works

- `RbROS2.spin_some(node)` runs the callbacks that are ready right now and
  returns immediately.
- Your own executor gives more control: `executor.spin_once(timeout)` waits
  for **one** ready callback (at most `timeout`) and runs it.
- `RbROS2.sleep_for` gives the middleware time to deliver the messages.
- The same node is both publisher and subscriber here - messages sent by the
  process come back to it.

## Running it

```bash
ruby manual_loop.rb
```

```text
Step 1: sum = 1
Step 2: sum = 3
Step 3: sum = 6
Step 4: sum = 10
Step 5: sum = 15
After spin_once: sum = 115 (/numbers)
```

> A node can be added to only one executor at a time. `RbROS2.spin_some`
> creates a temporary executor, which is why we add the node to our own
> executor only after the loop.
