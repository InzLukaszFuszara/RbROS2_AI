// Ruby callbacks invoked from rclcpp: GC registry, GVL handling and the Ruby
// threads (dispatcher and workers) that run callbacks requested by non-Ruby
// threads.
#include "rbros2.hpp"

#include <ruby/vm.h>

#include <condition_variable>
#include <cstdio>
#include <deque>
#include <mutex>
#include <set>
#include <unordered_map>

namespace rbros2
{
namespace
{

std::mutex registry_mutex;
std::unordered_map<VALUE, size_t> registry;

void registry_mark(void *)
{
  std::lock_guard<std::mutex> lock(registry_mutex);
  for (const auto & entry : registry) {rb_gc_mark(entry.first);}
}

const rb_data_type_t registry_type = {
  "RbROS2::CallbackRegistry", {registry_mark, nullptr, nullptr, nullptr, {nullptr}},
  nullptr, nullptr, 0};

struct Run
{
  VALUE (* invoke)(VALUE);
  void * data;
  int state;
};

// Work for the Ruby threads: a synchronous callback (run, the caller waits
// for done; executed by a worker) or an asynchronous function (owned by the
// queue; executed by the dispatcher thread, in order).
struct Job
{
  Run * run;
  bool done;
  std::function<void()> async;
};

// A Ruby thread waiting without the GVL; wake is set by its unblocking
// function (Thread#raise/kill, exit).
struct Waiter
{
  bool wake = false;
};

std::mutex dispatch_mutex;
std::condition_variable dispatcher_ready;
std::condition_variable workers_ready;
std::condition_variable jobs_done;
std::deque<Job *> async_jobs;
std::deque<Job *> sync_jobs;
// Workers waiting for a job, and workers requested but not yet waiting.
size_t idle_workers = 0;
size_t starting_workers = 0;
// Workers the dispatcher has to create.
size_t spawn_requests = 0;
size_t worker_count = 0;
bool dispatcher_started = false;
bool dispatcher_closed = false;
bool ruby_alive = true;

// Executors spinning in Ruby threads and the first unhandled callback error.
std::mutex spinning_mutex;
std::multiset<rclcpp::Executor *> spinning;
VALUE pending_error = Qnil;
thread_local bool defer_errors = false;

void * run_with_gvl(void * data)
{
  auto * r = static_cast<Run *>(data);
  rb_protect(r->invoke, reinterpret_cast<VALUE>(r->data), &r->state);
  return nullptr;
}

// Records the error of a callback that cannot unwind (GVL held) and cancels
// spinning executors so that the spinning Ruby thread can re-raise it.
void record_error(int state)
{
  VALUE error = rb_errinfo();
  rb_set_errinfo(Qnil);
  if (NIL_P(error)) {
    error = rb_exc_new_cstr(eError, "callback exited by throw/break");
  }
  if (NIL_P(pending_error)) {
    pending_error = error;
  } else {
    rb_warn("RbROS2 callback error dropped: %" PRIsVALUE, rb_inspect(error));
  }
  (void)state;
  std::lock_guard<std::mutex> lock(spinning_mutex);
  for (auto * executor : spinning) {executor->cancel();}
}

// Stops dispatching (a Ruby thread of the dispatcher exited, or the VM is
// gone): queued callbacks are dropped and their callers released.
void complete_all_jobs()
{
  std::lock_guard<std::mutex> lock(dispatch_mutex);
  dispatcher_closed = true;
  for (auto * job : async_jobs) {delete job;}
  async_jobs.clear();
  for (auto * job : sync_jobs) {job->done = true;}
  sync_jobs.clear();
  jobs_done.notify_all();
  dispatcher_ready.notify_all();
  workers_ready.notify_all();
}

void wake_waiter(void * data)
{
  std::lock_guard<std::mutex> lock(dispatch_mutex);
  static_cast<Waiter *>(data)->wake = true;
  dispatcher_ready.notify_all();
  workers_ready.notify_all();
}

// Runs a synchronous job with the GVL held and releases its caller.
void run_sync_job(Job * job)
{
  run_with_gvl(job->run);
  if (job->run->state) {record_error(job->run->state);}
  job->run->state = 0;
  std::lock_guard<std::mutex> lock(dispatch_mutex);
  job->done = true;
  jobs_done.notify_all();
}

// Worker: runs synchronous callbacks requested by threads unknown to Ruby.
// Each worker runs one callback at a time; the dispatcher creates more
// workers when all are busy, so callbacks of different rclcpp threads run
// concurrently (interleaved by the GVL like ordinary Ruby threads) and one
// callback may wait for another.
VALUE worker_loop(VALUE)
{
  Waiter waiter;
  {
    std::lock_guard<std::mutex> lock(dispatch_mutex);
    --starting_workers;
  }
  for (;;) {
    struct Take
    {
      Waiter * waiter;
      Job * job;
    } take{&waiter, nullptr};
    rb_thread_call_without_gvl(
      [](void * data) -> void * {
        auto * t = static_cast<Take *>(data);
        std::unique_lock<std::mutex> lock(dispatch_mutex);
        ++idle_workers;
        workers_ready.wait(lock, [&] {
            return !sync_jobs.empty() || dispatcher_closed || t->waiter->wake;
          });
        --idle_workers;
        t->waiter->wake = false;
        if (!sync_jobs.empty() && !dispatcher_closed) {
          t->job = sync_jobs.front();
          sync_jobs.pop_front();
        }
        return nullptr;
      }, &take, wake_waiter, &waiter);
    if (take.job) {run_sync_job(take.job);}
    rb_thread_check_ints();
    {
      std::lock_guard<std::mutex> lock(dispatch_mutex);
      if (dispatcher_closed) {break;}
    }
  }
  return Qnil;
}

VALUE close_dispatcher(VALUE)
{
  complete_all_jobs();
  return Qnil;
}

VALUE worker_thread(void *)
{
  return rb_ensure(worker_loop, Qnil, close_dispatcher, Qnil);
}

// Dispatcher: runs asynchronous jobs in order and creates workers.
VALUE dispatch_loop(VALUE)
{
  Waiter waiter;
  for (;;) {
    rb_thread_call_without_gvl(
      [](void * data) -> void * {
        auto * w = static_cast<Waiter *>(data);
        std::unique_lock<std::mutex> lock(dispatch_mutex);
        dispatcher_ready.wait(lock, [&] {
            return !async_jobs.empty() || spawn_requests > 0 || dispatcher_closed || w->wake;
          });
        w->wake = false;
        return nullptr;
      }, &waiter, wake_waiter, &waiter);
    rb_thread_check_ints();
    size_t spawn = 0;
    {
      std::lock_guard<std::mutex> lock(dispatch_mutex);
      if (dispatcher_closed) {break;}
      spawn = spawn_requests;
      spawn_requests = 0;
    }
    for (size_t i = 0; i < spawn; ++i) {
      VALUE thread = rb_thread_create(worker_thread, nullptr);
      rb_funcall(thread, rb_intern("name="), 1,
        rb_sprintf("RbROS2 worker %" PRIuSIZE, ++worker_count));
    }
    for (;;) {
      Job * job = nullptr;
      {
        std::lock_guard<std::mutex> lock(dispatch_mutex);
        if (async_jobs.empty()) {break;}
        job = async_jobs.front();
        async_jobs.pop_front();
      }
      try {
        job->async();
      } catch (const RubyError & e) {
        record_error(e.state);
      } catch (...) {
      }
      delete job;
    }
  }
  return Qnil;
}

VALUE dispatcher_thread(void *)
{
  return rb_ensure(dispatch_loop, Qnil, close_dispatcher, Qnil);
}

void ensure_dispatcher()
{
  if (dispatcher_started) {return;}
  dispatcher_started = true;
  VALUE thread = rb_thread_create(dispatcher_thread, nullptr);
  rb_funcall(thread, rb_intern("name="), 1, rb_str_new_cstr("RbROS2 dispatcher"));
}

// Runs a callback for a thread unknown to Ruby on a worker thread and waits
// for it; dropped when the dispatcher is gone.
void dispatch(Run * run)
{
  Job job{run, false, nullptr};
  std::unique_lock<std::mutex> lock(dispatch_mutex);
  if (dispatcher_closed || !dispatcher_started) {
    std::fprintf(stderr, "[RbROS2] callback dropped: Ruby dispatcher is not running\n");
    return;
  }
  sync_jobs.push_back(&job);
  if (sync_jobs.size() > idle_workers + starting_workers) {
    ++spawn_requests;
    ++starting_workers;
    dispatcher_ready.notify_all();
  }
  workers_ready.notify_one();
  jobs_done.wait(lock, [&] {return job.done;});
}

// Called when the VM is destroyed, after all at_exit handlers.
void vm_at_exit(ruby_vm_t *)
{
  ruby_alive = false;
  complete_all_jobs();
}

}  // namespace

Callback::Callback(VALUE proc)
: proc_(proc)
{
  ensure_dispatcher();
  std::lock_guard<std::mutex> lock(registry_mutex);
  ++registry[proc_];
}

Callback::~Callback()
{
  std::lock_guard<std::mutex> lock(registry_mutex);
  auto it = registry.find(proc_);
  if (it != registry.end() && --it->second == 0) {registry.erase(it);}
}

void Callback::run(VALUE (* invoke)(VALUE), void * data) const
{
  if (!ruby_alive) {return;}
  // A callback fired by a destructor run while Ruby frees objects (e.g. a
  // time jump callback when a node is freed by the GC or at exit) cannot run
  // Ruby code: skip it.
  if (freeing) {return;}
  if (ruby_native_thread_p() && !gvl_released && rb_during_gc()) {return;}
  Run r{invoke, data, 0};
  if (!ruby_native_thread_p()) {
    dispatch(&r);
    return;
  }
  if (gvl_released) {
    gvl_released = false;
    rb_thread_call_with_gvl(run_with_gvl, &r);
    gvl_released = true;
  } else {
    run_with_gvl(&r);
  }
  if (!r.state) {return;}
  if (!defer_errors) {throw RubyError{r.state};}
  if (gvl_released) {
    rb_thread_call_with_gvl(
      [](void * s) -> void * {
        record_error(*static_cast<int *>(s));
        return nullptr;
      }, &r.state);
  } else {
    record_error(r.state);
  }
}

SpinScope::SpinScope(rclcpp::Executor * executor, bool defer)
: executor_(executor), previous_defer_(defer_errors)
{
  defer_errors = defer;
  std::lock_guard<std::mutex> lock(spinning_mutex);
  spinning.insert(executor_);
}

SpinScope::~SpinScope()
{
  defer_errors = previous_defer_;
  std::lock_guard<std::mutex> lock(spinning_mutex);
  spinning.erase(spinning.find(executor_));
}

void post_to_ruby(std::function<void()> fn)
{
  std::lock_guard<std::mutex> lock(dispatch_mutex);
  if (dispatcher_closed || !dispatcher_started || !ruby_alive) {return;}
  async_jobs.push_back(new Job{nullptr, false, std::move(fn)});
  dispatcher_ready.notify_all();
}

void raise_callback_error()
{
  if (NIL_P(pending_error)) {return;}
  VALUE error = pending_error;
  pending_error = Qnil;
  rb_exc_raise(error);
}

void init_callback()
{
  // The data pointer must be non-null: Ruby skips the mark function of a
  // T_DATA object whose pointer is NULL.
  rb_gc_register_mark_object(TypedData_Wrap_Struct(0, &registry_type, &registry));
  rb_gc_register_address(&pending_error);
  ruby_vm_at_exit(vm_at_exit);
}

}  // namespace rbros2
