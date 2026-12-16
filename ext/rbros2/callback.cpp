// Ruby callbacks invoked from rclcpp: GC registry, GVL handling and the
// dispatcher thread that runs callbacks requested by non-Ruby threads.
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

// Work for the dispatcher thread: a synchronous callback (run, the caller
// waits for done) or an asynchronous function (owned by the queue).
struct Job
{
  Run * run;
  bool done;
  std::function<void()> async;
};

std::mutex dispatch_mutex;
std::condition_variable jobs_ready;
std::condition_variable jobs_done;
std::deque<Job *> jobs;
bool dispatcher_started = false;
bool dispatcher_closed = false;
bool dispatcher_wake = false;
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

void complete_all_jobs()
{
  std::lock_guard<std::mutex> lock(dispatch_mutex);
  dispatcher_closed = true;
  for (auto * job : jobs) {
    if (job->async) {
      delete job;
    } else {
      job->done = true;
    }
  }
  jobs.clear();
  jobs_done.notify_all();
}

void * wait_for_jobs(void *)
{
  std::unique_lock<std::mutex> lock(dispatch_mutex);
  jobs_ready.wait(lock, [] {return !jobs.empty() || dispatcher_wake;});
  dispatcher_wake = false;
  return nullptr;
}

void wake_dispatcher(void *)
{
  std::lock_guard<std::mutex> lock(dispatch_mutex);
  dispatcher_wake = true;
  jobs_ready.notify_all();
}

VALUE dispatch_loop(VALUE)
{
  for (;;) {
    rb_thread_call_without_gvl(wait_for_jobs, nullptr, wake_dispatcher, nullptr);
    rb_thread_check_ints();
    for (;;) {
      Job * job = nullptr;
      {
        std::lock_guard<std::mutex> lock(dispatch_mutex);
        if (jobs.empty()) {break;}
        job = jobs.front();
        jobs.pop_front();
      }
      if (job->async) {
        try {
          job->async();
        } catch (const RubyError & e) {
          record_error(e.state);
        } catch (...) {
        }
        delete job;
        continue;
      }
      run_with_gvl(job->run);
      if (job->run->state) {record_error(job->run->state);}
      job->run->state = 0;
      std::lock_guard<std::mutex> lock(dispatch_mutex);
      job->done = true;
      jobs_done.notify_all();
    }
  }
  return Qnil;
}

VALUE close_dispatcher(VALUE)
{
  complete_all_jobs();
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

// Runs a callback for a thread unknown to Ruby on the dispatcher thread and
// waits for it; dropped when the dispatcher is gone.
void dispatch(Run * run)
{
  Job job{run, false, nullptr};
  std::unique_lock<std::mutex> lock(dispatch_mutex);
  if (dispatcher_closed || !dispatcher_started) {
    std::fprintf(stderr, "[RbROS2] callback dropped: Ruby dispatcher is not running\n");
    return;
  }
  jobs.push_back(&job);
  jobs_ready.notify_all();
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
  jobs.push_back(new Job{nullptr, false, std::move(fn)});
  jobs_ready.notify_all();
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
