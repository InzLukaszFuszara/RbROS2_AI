// Low level API: wait sets and results, guard conditions, waitables, memory
// strategies, SerializedMessage, MessageInfo and manual timer execution.
#include "rbros2.hpp"

#include <atomic>
#include <cstring>
#include <optional>

#include <rclcpp/memory_strategies.hpp>

namespace rbros2
{
namespace
{

using GC = Wrap<rclcpp::GuardCondition>;
using SM = Wrap<rclcpp::SerializedMessage>;
using MI = Wrap<rclcpp::MessageInfo>;
using MS = Wrap<rclcpp::memory_strategy::MemoryStrategy>;
using T = Wrap<rclcpp::TimerBase>;

VALUE address(const void * p) {return p ? ULL2NUM(reinterpret_cast<uintptr_t>(p)) : Qnil;}

// Waitable implemented in Ruby: ready when its guard condition is triggered;
// take_data and execute call the Ruby object.
class RubyWaitable : public rclcpp::Waitable
{
public:
  RubyWaitable(VALUE take_data, VALUE execute, rclcpp::Context::SharedPtr context)
  : take_data_(make_callback(take_data)), execute_(make_callback(execute)), guard_(context) {}

  void add_to_wait_set(rcl_wait_set_t & wait_set) override {guard_.add_to_wait_set(wait_set);}

  bool is_ready(const rcl_wait_set_t & wait_set) override
  {
    const auto * handle = &guard_.get_rcl_guard_condition();
    for (size_t i = 0; i < wait_set.size_of_guard_conditions; ++i) {
      if (wait_set.guard_conditions[i] == handle) {return true;}
    }
    return false;
  }

  std::shared_ptr<void> take_data() override
  {
    std::shared_ptr<void> data;
    (*take_data_)([] {return Qundef;}, [&](VALUE value) {data = make_callback(value);});
    return data;
  }

  std::shared_ptr<void> take_data_by_entity_id(size_t) override {return take_data();}

  void execute(const std::shared_ptr<void> & data) override
  {
    VALUE value = data ? std::static_pointer_cast<Callback>(data)->proc() : Qnil;
    (*execute_)([value] {return value;});
  }

  size_t get_number_of_ready_guard_conditions() override {return 1;}

  void set_on_ready_callback(std::function<void(size_t, int)> callback) override
  {
    guard_.set_on_trigger_callback([callback](size_t count) {callback(count, 0);});
  }

  void clear_on_ready_callback() override {guard_.set_on_trigger_callback(nullptr);}

  void trigger() {guard_.trigger();}

private:
  CallbackPtr take_data_;
  CallbackPtr execute_;
  rclcpp::GuardCondition guard_;
};

using W = Wrap<RubyWaitable>;

// Result of the last wait of a wait set, seen through RbROS2::WaitResult.
struct WaitResultHandle
{
  virtual ~WaitResultHandle() = default;
  virtual rclcpp::WaitResultKind kind() = 0;
  virtual const void * next_ready_subscription() = 0;
  virtual const void * next_ready_service() = 0;
  virtual const void * next_ready_client() = 0;
  virtual const void * next_ready_waitable() = 0;
  virtual std::pair<rclcpp::TimerBase::SharedPtr, size_t> peek_next_ready_timer(size_t start) = 0;
  virtual void clear_timer_with_index(size_t index) = 0;
};

using R = Wrap<WaitResultHandle>;

// A wait set and the result of its last wait (rclcpp allows one at a time;
// the result is released before the next wait or modification).
template<class WS>
struct WaitSetHolder
{
  std::shared_ptr<WS> wait_set;
  std::optional<rclcpp::WaitResult<WS>> result;
  uint64_t generation = 0;

  void release()
  {
    result.reset();
    ++generation;
  }
};

template<class WS>
struct WaitResultRef : WaitResultHandle
{
  std::shared_ptr<WaitSetHolder<WS>> holder;
  uint64_t generation;

  WaitResultRef(std::shared_ptr<WaitSetHolder<WS>> h, uint64_t g)
  : holder(std::move(h)), generation(g) {}

  rclcpp::WaitResult<WS> * get()
  {
    return holder->generation == generation && holder->result ? &*holder->result : nullptr;
  }

  rclcpp::WaitResultKind kind() override
  {
    auto * r = get();
    return r ? r->kind() : rclcpp::WaitResultKind::Invalid;
  }

  const void * next_ready_subscription() override
  {
    auto * r = get();
    return r ? r->next_ready_subscription().get() : nullptr;
  }

  const void * next_ready_service() override
  {
    auto * r = get();
    return r ? r->next_ready_service().get() : nullptr;
  }

  const void * next_ready_client() override
  {
    auto * r = get();
    return r ? r->next_ready_client().get() : nullptr;
  }

  const void * next_ready_waitable() override
  {
    auto * r = get();
    return r ? r->next_ready_waitable().get() : nullptr;
  }

  std::pair<rclcpp::TimerBase::SharedPtr, size_t> peek_next_ready_timer(size_t start) override
  {
    auto * r = get();
    return r ? r->peek_next_ready_timer(start) : std::make_pair(nullptr, start);
  }

  void clear_timer_with_index(size_t index) override
  {
    auto * r = get();
    if (!r) {throw std::runtime_error("wait result is no longer valid");}
    r->clear_timer_with_index(index);
  }
};

const EnumName<rclcpp::WaitResultKind> kResultKinds[] = {
  {"ready", rclcpp::WaitResultKind::Ready},
  {"timeout", rclcpp::WaitResultKind::Timeout},
  {"empty", rclcpp::WaitResultKind::Empty},
  {"invalid", rclcpp::WaitResultKind::Invalid}};

// WaitSet / ThreadSafeWaitSet

template<class WS>
struct WaitSetBinding
{
  using H = Wrap<WaitSetHolder<WS>>;

  static VALUE initialize(VALUE self, VALUE context)
  {
    auto ctx = to_context(context);
    H::ptr(self) = guard([&] {
        auto h = std::make_shared<WaitSetHolder<WS>>();
        h->wait_set.reset(new WS({}, {}, {}, {}, {}, {}, ctx));
        return h;
      });
    return self;
  }

  // Adds or removes an entity of the given kind; returns its address.
  static VALUE change(VALUE self, VALUE kind, VALUE entity, VALUE add)
  {
    auto & h = H::ref(self);
    auto & ws = *h.wait_set;
    bool adding = RTEST(add);
    ID k = rb_sym2id(kind);
    const void * where = nullptr;
    std::function<void()> op;
    if (k == rb_intern("subscription")) {
      auto e = Wrap<rclcpp::SubscriptionBase>::ptr(entity);
      where = e.get();
      op = [&ws, e, adding] {adding ? ws.add_subscription(e) : ws.remove_subscription(e);};
    } else if (k == rb_intern("guard_condition")) {
      auto e = GC::ptr(entity);
      where = e.get();
      op = [&ws, e, adding] {adding ? ws.add_guard_condition(e) : ws.remove_guard_condition(e);};
    } else if (k == rb_intern("timer")) {
      auto e = T::ptr(entity);
      where = e.get();
      op = [&ws, e, adding] {adding ? ws.add_timer(e) : ws.remove_timer(e);};
    } else if (k == rb_intern("client")) {
      auto e = to_client_base(entity);
      where = e.get();
      op = [&ws, e, adding] {adding ? ws.add_client(e) : ws.remove_client(e);};
    } else {
      auto e = to_waitable(entity);
      where = e.get();
      op = [&ws, e, adding] {adding ? ws.add_waitable(e) : ws.remove_waitable(e);};
    }
    guard([&] {
        h.release();
        op();
      });
    return address(where);
  }

  static VALUE change_service(VALUE self, VALUE entity, VALUE add)
  {
    auto & h = H::ref(self);
    auto e = to_service_base(entity);
    bool adding = RTEST(add);
    guard([&] {
        h.release();
        adding ? h.wait_set->add_service(e) : h.wait_set->remove_service(e);
      });
    return address(e.get());
  }

  static VALUE prune_deleted_entities(VALUE self)
  {
    auto & h = H::ref(self);
    guard([&] {
        h.release();
        h.wait_set->prune_deleted_entities();
      });
    return Qnil;
  }

  static VALUE wait(VALUE self, VALUE timeout)
  {
    auto h = H::ptr(self);
    auto limit = NIL_P(timeout) ? std::chrono::nanoseconds(-1) : to_nanoseconds(timeout);
    auto generation = guard([&] {
        h->release();
        std::atomic<bool> stop{false};
        auto deadline = std::chrono::steady_clock::now() + limit;
        without_gvl([&] {
            constexpr auto slice = std::chrono::milliseconds(50);
            for (;;) {
              auto left = deadline - std::chrono::steady_clock::now();
              auto step = limit.count() < 0 ? slice :
              std::max(std::min<std::chrono::nanoseconds>(slice, left), std::chrono::nanoseconds(0));
              auto result = h->wait_set->wait(step);
              bool expired = limit.count() >= 0 && std::chrono::steady_clock::now() >= deadline;
              if (result.kind() != rclcpp::WaitResultKind::Timeout || expired || stop) {
                h->result.emplace(std::move(result));
                return true;
              }
            }
          },
          [](void * flag) {*static_cast<std::atomic<bool> *>(flag) = true;}, &stop);
        return h->generation;
      });
    return R::wrap(std::static_pointer_cast<WaitResultHandle>(
               std::make_shared<WaitResultRef<WS>>(h, generation)));
  }

  static VALUE release(VALUE self)
  {
    H::ref(self).release();
    return Qnil;
  }

  static void define(const char * name)
  {
    VALUE k = H::define(name);
    rb_define_private_method(k, "native_initialize", RUBY_METHOD_FUNC(initialize), 1);
    rb_define_private_method(k, "native_change", RUBY_METHOD_FUNC(change), 3);
    rb_define_private_method(k, "native_change_service", RUBY_METHOD_FUNC(change_service), 2);
    rb_define_private_method(k, "native_prune_deleted_entities", RUBY_METHOD_FUNC(prune_deleted_entities), 0);
    rb_define_private_method(k, "native_wait", RUBY_METHOD_FUNC(wait), 1);
    rb_define_private_method(k, "native_release", RUBY_METHOD_FUNC(release), 0);
  }
};

// WaitResult

VALUE r_kind(VALUE self)
{
  auto & r = R::ref(self);
  return to_sym(kResultKinds, guard([&] {return r.kind();}));
}

#define NEXT_READY(entity) \
  VALUE r_next_ready_ ## entity(VALUE self) \
  { \
    auto & r = R::ref(self); \
    return address(guard([&] {return r.next_ready_ ## entity();})); \
  }

NEXT_READY(subscription)
NEXT_READY(service)
NEXT_READY(client)
NEXT_READY(waitable)

VALUE r_peek_next_ready_timer(VALUE self, VALUE start)
{
  auto & r = R::ref(self);
  auto s = NUM2SIZET(start);
  auto [timer, index] = guard([&] {return r.peek_next_ready_timer(s);});
  return rb_assoc_new(address(timer.get()), SIZET2NUM(index));
}

VALUE r_clear_timer_with_index(VALUE self, VALUE index)
{
  auto & r = R::ref(self);
  auto i = NUM2SIZET(index);
  guard([&] {r.clear_timer_with_index(i);});
  return Qnil;
}

// GuardCondition

VALUE gc_initialize(VALUE self, VALUE context)
{
  auto ctx = to_context(context);
  GC::ptr(self) = guard([&] {return std::make_shared<rclcpp::GuardCondition>(ctx);});
  return self;
}

VALUE gc_trigger(VALUE self)
{
  auto & g = GC::ref(self);
  guard([&] {g.trigger();});
  return Qnil;
}

VALUE gc_on_trigger(VALUE self, VALUE callback)
{
  auto & g = GC::ref(self);
  auto cb = NIL_P(callback) ? nullptr : async_count_callback(callback);
  guard([&] {g.set_on_trigger_callback(cb);});
  return Qnil;
}

// Waitable

VALUE w_initialize(VALUE self, VALUE take_data, VALUE execute, VALUE context)
{
  auto ctx = to_context(context);
  W::ptr(self) = guard([&] {return std::make_shared<RubyWaitable>(take_data, execute, ctx);});
  return self;
}

VALUE w_trigger(VALUE self)
{
  auto & w = W::ref(self);
  guard([&] {w.trigger();});
  return Qnil;
}

VALUE w_number_of_ready_guard_conditions(VALUE self)
{
  return SIZET2NUM(W::ref(self).get_number_of_ready_guard_conditions());
}

VALUE w_address(VALUE self) {return address(static_cast<rclcpp::Waitable *>(W::ptr(self).get()));}

// MemoryStrategy

VALUE m_create_default_strategy(VALUE)
{
  return MS::wrap(guard([] {return rclcpp::memory_strategies::create_default_strategy();}));
}

VALUE eo_memory_strategy(VALUE self)
{
  auto & s = Wrap<rclcpp::ExecutorOptions>::ref(self).memory_strategy;
  return s ? MS::wrap(s) : Qnil;
}

VALUE eo_set_memory_strategy(VALUE self, VALUE strategy)
{
  Wrap<rclcpp::ExecutorOptions>::ref(self).memory_strategy = NIL_P(strategy) ? nullptr : MS::ptr(strategy);
  return strategy;
}

// SerializedMessage

VALUE sm_initialize(VALUE self, VALUE arg)
{
  if (RB_INTEGER_TYPE_P(arg) || NIL_P(arg)) {
    auto capacity = NIL_P(arg) ? 0 : NUM2SIZET(arg);
    SM::ptr(self) = guard([&] {return std::make_shared<rclcpp::SerializedMessage>(capacity);});
  } else {
    SM::ptr(self) = std::make_shared<rclcpp::SerializedMessage>(to_serialized_message(arg));
  }
  return self;
}

VALUE sm_size(VALUE self) {return SIZET2NUM(SM::ref(self).size());}
VALUE sm_capacity(VALUE self) {return SIZET2NUM(SM::ref(self).capacity());}

VALUE sm_reserve(VALUE self, VALUE capacity)
{
  auto & m = SM::ref(self);
  auto c = NUM2SIZET(capacity);
  guard([&] {m.reserve(c);});
  return Qnil;
}

VALUE sm_release(VALUE self)
{
  auto & m = SM::ref(self);
  VALUE bytes = bytes_to_rb(m);
  auto raw = m.release_rcl_serialized_message();
  (void)rmw_serialized_message_fini(&raw);
  return bytes;
}

VALUE sm_to_s(VALUE self) {return bytes_to_rb(SM::ref(self));}

// MessageInfo

const rmw_message_info_t & info(VALUE self) {return MI::ref(self).get_rmw_message_info();}

VALUE mi_source_timestamp(VALUE self) {return LL2NUM(info(self).source_timestamp);}
VALUE mi_received_timestamp(VALUE self) {return LL2NUM(info(self).received_timestamp);}
VALUE mi_publication_sequence_number(VALUE self) {return ULL2NUM(info(self).publication_sequence_number);}
VALUE mi_reception_sequence_number(VALUE self) {return ULL2NUM(info(self).reception_sequence_number);}
VALUE mi_from_intra_process(VALUE self) {return to_rb(info(self).from_intra_process);}

VALUE mi_publisher_gid(VALUE self)
{
  VALUE out = rb_ary_new();
  for (auto byte : info(self).publisher_gid.data) {rb_ary_push(out, UINT2NUM(byte));}
  return out;
}

// Timer::call / execute_callback

struct TimerCallData
{
  std::shared_ptr<void> data;
};

using TD = Wrap<TimerCallData>;

VALUE t_call(VALUE self)
{
  auto & t = T::ref(self);
  auto data = guard([&] {return t.call();});
  return data ? TD::wrap(std::make_shared<TimerCallData>(TimerCallData{data})) : Qnil;
}

VALUE t_execute_callback(VALUE self, VALUE data)
{
  auto t = T::ptr(self);
  auto d = TD::ref(data).data;
  guard([&] {t->execute_callback(d);});
  return Qnil;
}

}  // namespace

VALUE to_rb(const rclcpp::SerializedMessage & message) {return SM::wrap(message);}
VALUE to_rb(const rclcpp::MessageInfo & message_info) {return MI::wrap(message_info);}

VALUE bytes_to_rb(const rclcpp::SerializedMessage & message)
{
  const auto & raw = message.get_rcl_serialized_message();
  return rb_str_new(reinterpret_cast<const char *>(raw.buffer), static_cast<long>(raw.buffer_length));
}

rclcpp::SerializedMessage to_serialized_message(VALUE value)
{
  if (rb_typeddata_is_kind_of(value, &SM::type)) {return SM::ref(value);}
  StringValue(value);
  auto length = static_cast<size_t>(RSTRING_LEN(value));
  return guard([&] {
      rclcpp::SerializedMessage message(length);
      auto & raw = message.get_rcl_serialized_message();
      std::memcpy(raw.buffer, RSTRING_PTR(value), length);
      raw.buffer_length = length;
      return message;
    });
}

rclcpp::Waitable::SharedPtr to_waitable(VALUE waitable)
{
  if (auto server = action_server_waitable(waitable)) {return server;}
  if (auto client = action_client_waitable(waitable)) {return client;}
  return W::ptr(waitable);
}

void init_lowlevel()
{
  WaitSetBinding<rclcpp::WaitSet>::define("WaitSet");
  WaitSetBinding<rclcpp::ThreadSafeWaitSet>::define("ThreadSafeWaitSet");

  VALUE r = R::define("WaitResult");
  rb_undef_alloc_func(r);
  rb_define_method(r, "kind", RUBY_METHOD_FUNC(r_kind), 0);
  rb_define_private_method(r, "native_next_ready_subscription", RUBY_METHOD_FUNC(r_next_ready_subscription), 0);
  rb_define_private_method(r, "native_next_ready_service", RUBY_METHOD_FUNC(r_next_ready_service), 0);
  rb_define_private_method(r, "native_next_ready_client", RUBY_METHOD_FUNC(r_next_ready_client), 0);
  rb_define_private_method(r, "native_next_ready_waitable", RUBY_METHOD_FUNC(r_next_ready_waitable), 0);
  rb_define_private_method(r, "native_peek_next_ready_timer", RUBY_METHOD_FUNC(r_peek_next_ready_timer), 1);
  rb_define_method(r, "clear_timer_with_index", RUBY_METHOD_FUNC(r_clear_timer_with_index), 1);

  VALUE gc = GC::define("GuardCondition");
  rb_define_private_method(gc, "native_initialize", RUBY_METHOD_FUNC(gc_initialize), 1);
  rb_define_method(gc, "trigger", RUBY_METHOD_FUNC(gc_trigger), 0);
  rb_define_private_method(gc, "native_on_trigger", RUBY_METHOD_FUNC(gc_on_trigger), 1);

  VALUE w = W::define("Waitable");
  rb_define_private_method(w, "native_initialize", RUBY_METHOD_FUNC(w_initialize), 3);
  rb_define_method(w, "trigger", RUBY_METHOD_FUNC(w_trigger), 0);
  rb_define_method(w, "number_of_ready_guard_conditions",
                   RUBY_METHOD_FUNC(w_number_of_ready_guard_conditions), 0);
  rb_define_private_method(w, "native_address", RUBY_METHOD_FUNC(w_address), 0);

  VALUE ms = MS::define("MemoryStrategy");
  rb_undef_alloc_func(ms);
  VALUE strategies = rb_define_module_under(mRbROS2, "MemoryStrategies");
  rb_define_module_function(strategies, "create_default_strategy",
                            RUBY_METHOD_FUNC(m_create_default_strategy), 0);
  VALUE eo = Wrap<rclcpp::ExecutorOptions>::klass;
  rb_define_method(eo, "memory_strategy", RUBY_METHOD_FUNC(eo_memory_strategy), 0);
  rb_define_method(eo, "memory_strategy=", RUBY_METHOD_FUNC(eo_set_memory_strategy), 1);

  VALUE sm = SM::define("SerializedMessage");
  rb_define_private_method(sm, "native_initialize", RUBY_METHOD_FUNC(sm_initialize), 1);
  rb_define_method(sm, "size", RUBY_METHOD_FUNC(sm_size), 0);
  rb_define_method(sm, "capacity", RUBY_METHOD_FUNC(sm_capacity), 0);
  rb_define_method(sm, "reserve", RUBY_METHOD_FUNC(sm_reserve), 1);
  rb_define_method(sm, "release", RUBY_METHOD_FUNC(sm_release), 0);
  rb_define_method(sm, "to_s", RUBY_METHOD_FUNC(sm_to_s), 0);

  VALUE mi = MI::define("MessageInfo");
  rb_undef_alloc_func(mi);
  rb_define_method(mi, "source_timestamp", RUBY_METHOD_FUNC(mi_source_timestamp), 0);
  rb_define_method(mi, "received_timestamp", RUBY_METHOD_FUNC(mi_received_timestamp), 0);
  rb_define_method(mi, "publication_sequence_number", RUBY_METHOD_FUNC(mi_publication_sequence_number), 0);
  rb_define_method(mi, "reception_sequence_number", RUBY_METHOD_FUNC(mi_reception_sequence_number), 0);
  rb_define_method(mi, "publisher_gid", RUBY_METHOD_FUNC(mi_publisher_gid), 0);
  rb_define_method(mi, "from_intra_process?", RUBY_METHOD_FUNC(mi_from_intra_process), 0);

  VALUE td = TD::define("TimerCallData");
  rb_undef_alloc_func(td);
  VALUE t = T::klass;
  rb_define_method(t, "call", RUBY_METHOD_FUNC(t_call), 0);
  rb_define_method(t, "execute_callback", RUBY_METHOD_FUNC(t_execute_callback), 1);
}

}  // namespace rbros2
