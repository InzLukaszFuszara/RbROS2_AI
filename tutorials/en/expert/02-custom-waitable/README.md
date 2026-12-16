---
title: Custom Waitable
summary: Create your own event source for the executor, fed with jobs from other Ruby threads.
---

An executor waits for subscriptions, timers, services - and for `Waitable`
objects. A custom `Waitable` lets you plug any event into the executor: data
from a device, a job queue, the result of a background computation.

## Code

<!-- file: job_queue.rb -->

## How it works

- The class inherits from `RbROS2::Waitable`. An internal guard condition
  signals readiness - `trigger` wakes the executor up (from any thread).
- The executor calls two methods:
  - `take_data` - takes the data to process (here: a job from the queue),
  - `execute(data)` - processes it in the executor thread, like the node's
    other callbacks.
- `node.node_waitables_interface.add_waitable(queue)` adds the object to the
  node's default callback group (the optional second argument is a group).
- Jobs from threads therefore need no synchronization with the node code -
  they run one after another, next to the timer.

## Running it

```bash
ruby job_queue.rb
```

```text
[INFO] [...] [job_queue]: Job from thread 0 ran in the executor (1/3)
[INFO] [...] [job_queue]: Timer still running
[INFO] [...] [job_queue]: Job from thread 1 ran in the executor (2/3)
[INFO] [...] [job_queue]: Timer still running
[INFO] [...] [job_queue]: Job from thread 2 ran in the executor (3/3)
Ran 3 jobs
```
