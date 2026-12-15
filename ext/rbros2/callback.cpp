// Ruby callbacks invoked from rclcpp: GC registry and GVL handling.
#include "rbros2.hpp"

#include <cstdio>
#include <mutex>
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

void * run_with_gvl(void * data)
{
  auto * r = static_cast<Run *>(data);
  rb_protect(r->invoke, reinterpret_cast<VALUE>(r->data), &r->state);
  return nullptr;
}

}  // namespace

Callback::Callback(VALUE proc)
: proc_(proc)
{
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
  if (!ruby_native_thread_p()) {
    std::fprintf(stderr, "[RbROS2] callback dropped: called from a non-Ruby thread\n");
    return;
  }
  Run r{invoke, data, 0};
  if (gvl_released) {
    gvl_released = false;
    rb_thread_call_with_gvl(run_with_gvl, &r);
    gvl_released = true;
  } else {
    run_with_gvl(&r);
  }
  if (r.state) {throw RubyError{r.state};}
}

void init_callback()
{
  rb_gc_register_mark_object(TypedData_Wrap_Struct(0, &registry_type, nullptr));
}

}  // namespace rbros2
