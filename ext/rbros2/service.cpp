// Services and clients: Node::create_service, Node::create_client,
// rclcpp::ServiceBase / rclcpp::ClientBase operations, request futures and
// rclcpp::spin_until_future_complete. Service types are loaded at runtime
// (rclcpp::get_service_typesupport_handle), so the concrete service and
// client are ServiceBase / ClientBase subclasses working on introspection
// message buffers, as rclcpp::GenericClient does.
#include "rbros2.hpp"

#include <atomic>
#include <future>
#include <map>
#include <mutex>

#include <rclcpp/typesupport_helpers.hpp>

namespace rbros2
{

struct ServiceType
{
  std::string name;
  std::shared_ptr<rcpputils::SharedLibrary> library;
  const rosidl_service_type_support_t * type_support{};
  std::shared_ptr<MessageType> request;
  std::shared_ptr<MessageType> response;
};

using ResponseFuture = std::shared_future<std::shared_ptr<void>>;

VALUE header_to_rb(const rmw_request_id_t & header)
{
  VALUE guid = rb_ary_new();
  for (auto byte : header.writer_guid) {rb_ary_push(guid, INT2NUM(byte));}
  return rb_ary_new_from_args(2, guid, LL2NUM(header.sequence_number));
}

rmw_request_id_t header_from_rb(VALUE header)
{
  rmw_request_id_t id{};
  VALUE guid = rb_Array(rb_ary_entry(header, 0));
  for (long i = 0; i < RARRAY_LEN(guid) && i < static_cast<long>(sizeof(id.writer_guid)); ++i) {
    id.writer_guid[i] = static_cast<int8_t>(NUM2INT(rb_ary_entry(guid, i)));
  }
  id.sequence_number = NUM2LL(rb_ary_entry(header, 1));
  return id;
}

namespace
{

using N = Wrap<rclcpp::Node>;
using Q = Wrap<rclcpp::QoS>;
using ST = Wrap<ServiceType>;
using F = Wrap<FutureHandle>;

// rclcpp::Client<T>::FutureAndRequestId equivalent for runtime types.
std::shared_ptr<FutureHandle> response_future(
  ResponseFuture future, int64_t request_id, std::shared_ptr<ServiceType> type)
{
  auto handle = std::make_shared<TypedFuture<std::shared_ptr<void>>>(
    std::move(future), [type](const std::shared_ptr<void> & response) {
      return message_to_hash(type->response->members, response.get());
    });
  handle->request_id = request_id;
  return handle;
}

class Service : public rclcpp::ServiceBase
{
public:
  Service(
    std::shared_ptr<rcl_node_t> node_handle, const std::string & service_name,
    std::shared_ptr<ServiceType> type, const rclcpp::QoS & qos, CallbackPtr callback)
  : ServiceBase(node_handle), type_(std::move(type)), callback_(std::move(callback))
  {
    service_handle_ = std::shared_ptr<rcl_service_t>(
      new rcl_service_t, [handle = node_handle_](rcl_service_t * service) {
        if (rcl_service_fini(service, handle.get()) != RCL_RET_OK) {rcl_reset_error();}
        delete service;
      });
    *service_handle_ = rcl_get_zero_initialized_service();
    rcl_service_options_t options = rcl_service_get_default_options();
    options.qos = qos.get_rmw_qos_profile();
    rcl_ret_t ret = rcl_service_init(
      service_handle_.get(), node_handle.get(), type_->type_support, service_name.c_str(), &options);
    if (ret != RCL_RET_OK) {
      if (ret == RCL_RET_SERVICE_NAME_INVALID) {
        rcl_reset_error();
        rclcpp::expand_topic_or_service_name(
          service_name, rcl_node_get_name(node_handle.get()),
          rcl_node_get_namespace(node_handle.get()), true);
      }
      rclcpp::exceptions::throw_from_rcl_error(ret, "could not create service");
    }
  }

  // Service::configure_introspection for the runtime service type.
  void configure_introspection(
    const rclcpp::Clock::SharedPtr & clock, const rclcpp::QoS & qos,
    rcl_service_introspection_state_t state)
  {
    rcl_publisher_options_t options = rcl_publisher_get_default_options();
    options.qos = qos.get_rmw_qos_profile();
    rcl_ret_t ret = rcl_service_configure_service_introspection(
      service_handle_.get(), node_handle_.get(), clock->get_clock_handle(), type_->type_support,
      options, state);
    if (ret != RCL_RET_OK) {
      rclcpp::exceptions::throw_from_rcl_error(ret, "failed to configure service introspection");
    }
  }

  std::shared_ptr<void> create_request() override {return make_message(type_->request->members);}

  std::shared_ptr<rmw_request_id_t> create_request_header() override
  {
    return std::make_shared<rmw_request_id_t>();
  }

  void handle_request(
    std::shared_ptr<rmw_request_id_t> header, std::shared_ptr<void> request) override
  {
    auto response = make_message(type_->response->members);
    bool respond = true;  // false: deferred response (the callback returned nil)
    (*callback_)(
      [&] {
        return rb_ary_new_from_args(
          2, header_to_rb(*header), message_to_hash(type_->request->members, request.get()));
      },
      [&](VALUE result) {
        respond = !NIL_P(result);
        if (respond) {message_from_hash(type_->response->members, response.get(), result);}
      });
    if (respond) {send_response(*header, response.get());}
  }

  void send_response(rmw_request_id_t & header, void * response)
  {
    rcl_ret_t ret = rcl_send_response(get_service_handle().get(), &header, response);
    if (ret == RCL_RET_TIMEOUT) {
      RCLCPP_WARN(rclcpp::get_logger("rclcpp"), "failed to send response to %s (timeout): %s",
                  get_service_name(), rcl_get_error_string().str);
      rcl_reset_error();
      return;
    }
    if (ret != RCL_RET_OK) {rclcpp::exceptions::throw_from_rcl_error(ret, "failed to send response");}
  }

  const std::shared_ptr<ServiceType> & type() const {return type_;}

private:
  std::shared_ptr<ServiceType> type_;
  CallbackPtr callback_;
};

class Client : public rclcpp::ClientBase
{
public:
  Client(
    rclcpp::node_interfaces::NodeBaseInterface * node_base,
    rclcpp::node_interfaces::NodeGraphInterface::SharedPtr node_graph,
    const std::string & service_name, std::shared_ptr<ServiceType> type, const rclcpp::QoS & qos)
  : ClientBase(node_base, std::move(node_graph)), type_(std::move(type))
  {
    rcl_client_options_t options = rcl_client_get_default_options();
    options.qos = qos.get_rmw_qos_profile();
    rcl_ret_t ret = rcl_client_init(
      get_client_handle().get(), get_rcl_node_handle(), type_->type_support,
      service_name.c_str(), &options);
    if (ret != RCL_RET_OK) {
      if (ret == RCL_RET_SERVICE_NAME_INVALID) {
        rcl_reset_error();
        rclcpp::expand_topic_or_service_name(
          service_name, rcl_node_get_name(get_rcl_node_handle()),
          rcl_node_get_namespace(get_rcl_node_handle()), true);
      }
      rclcpp::exceptions::throw_from_rcl_error(ret, "could not create client");
    }
  }

  std::shared_ptr<void> create_response() override {return make_message(type_->response->members);}

  std::shared_ptr<rmw_request_id_t> create_request_header() override
  {
    return std::make_shared<rmw_request_id_t>();
  }

  void handle_response(
    std::shared_ptr<rmw_request_id_t> header, std::shared_ptr<void> response) override
  {
    Pending pending;
    {
      std::lock_guard<std::mutex> lock(mutex_);
      auto it = pending_.find(header->sequence_number);
      if (it == pending_.end()) {
        RCLCPP_ERROR(rclcpp::get_logger("rclcpp"), "Received invalid sequence number. Ignoring...");
        return;
      }
      pending = std::move(it->second);
      pending_.erase(it);
    }
    pending.promise.set_value(response);
    if (pending.callback) {
      auto handle = response_future(pending.future, header->sequence_number, type_);
      (*pending.callback)([&] {return F::wrap(handle);});
    }
  }

  std::shared_ptr<FutureHandle> async_send_request(void * request, CallbackPtr callback)
  {
    int64_t sequence_number;
    rcl_ret_t ret = rcl_send_request(get_client_handle().get(), request, &sequence_number);
    if (ret != RCL_RET_OK) {rclcpp::exceptions::throw_from_rcl_error(ret, "failed to send request");}
    std::lock_guard<std::mutex> lock(mutex_);
    Pending & pending = pending_[sequence_number];
    pending.time = std::chrono::system_clock::now();
    pending.future = pending.promise.get_future().share();
    pending.callback = std::move(callback);
    return response_future(pending.future, sequence_number, type_);
  }

  bool remove_pending_request(int64_t request_id)
  {
    std::lock_guard<std::mutex> lock(mutex_);
    return pending_.erase(request_id) != 0u;
  }

  size_t prune_pending_requests()
  {
    std::lock_guard<std::mutex> lock(mutex_);
    auto count = pending_.size();
    pending_.clear();
    return count;
  }

  size_t prune_requests_older_than(
    std::chrono::system_clock::time_point time, std::vector<int64_t> * pruned)
  {
    std::lock_guard<std::mutex> lock(mutex_);
    size_t count = 0;
    for (auto it = pending_.begin(); it != pending_.end(); ) {
      if (it->second.time < time) {
        if (pruned) {pruned->push_back(it->first);}
        it = pending_.erase(it);
        ++count;
      } else {
        ++it;
      }
    }
    return count;
  }

  const std::shared_ptr<ServiceType> & type() const {return type_;}

  bool context_valid() const {return context_->is_valid();}

  // Client::configure_introspection for the runtime service type.
  void configure_introspection(
    const rclcpp::Clock::SharedPtr & clock, const rclcpp::QoS & qos,
    rcl_service_introspection_state_t state)
  {
    rcl_publisher_options_t options = rcl_publisher_get_default_options();
    options.qos = qos.get_rmw_qos_profile();
    rcl_ret_t ret = rcl_client_configure_service_introspection(
      client_handle_.get(), node_handle_.get(), clock->get_clock_handle(), type_->type_support,
      options, state);
    if (ret != RCL_RET_OK) {
      rclcpp::exceptions::throw_from_rcl_error(ret, "failed to configure client introspection");
    }
  }

private:
  struct Pending
  {
    std::chrono::system_clock::time_point time;
    std::promise<std::shared_ptr<void>> promise;
    ResponseFuture future;
    CallbackPtr callback;
  };

  std::shared_ptr<ServiceType> type_;
  std::mutex mutex_;
  std::map<int64_t, Pending> pending_;
};

using S = Wrap<Service>;
using C = Wrap<Client>;

// Waits in short slices so that a Ruby interrupt (flag set by the ubf) can
// stop the wait. Returns the last future status.
std::future_status wait_future(
  const FutureHandle & future, std::chrono::nanoseconds timeout = std::chrono::nanoseconds(-1))
{
  std::atomic<bool> stop{false};
  auto deadline = std::chrono::steady_clock::now() + timeout;
  auto status = without_gvl([&] {
        constexpr auto slice = std::chrono::milliseconds(20);
        while (!stop) {
          auto step = timeout.count() < 0 ? slice :
          std::min<std::chrono::nanoseconds>(slice, deadline - std::chrono::steady_clock::now());
          auto s = future.wait_for(std::max(step, std::chrono::nanoseconds(0)));
          if (s != std::future_status::timeout || (timeout.count() >= 0 &&
            std::chrono::steady_clock::now() >= deadline))
          {
            return s;
          }
        }
        return std::future_status::timeout;
      },
      [](void * flag) {*static_cast<std::atomic<bool> *>(flag) = true;}, &stop);
  return status;
}

VALUE status_to_rb(std::future_status status)
{
  switch (status) {
    case std::future_status::ready: return ID2SYM(rb_intern("ready"));
    case std::future_status::timeout: return ID2SYM(rb_intern("timeout"));
    default: return ID2SYM(rb_intern("deferred"));
  }
}

std::chrono::system_clock::time_point to_time_point(VALUE time)
{
  auto ns = Wrap<rclcpp::Time>::ref(time).nanoseconds();
  return std::chrono::system_clock::time_point(
    std::chrono::duration_cast<std::chrono::system_clock::duration>(std::chrono::nanoseconds(ns)));
}

// ServiceType

VALUE st_initialize(VALUE self, VALUE name, VALUE request, VALUE response)
{
  auto type = to_str(name);
  auto req = Wrap<MessageType>::ptr(request);
  auto res = Wrap<MessageType>::ptr(response);
  ST::ptr(self) = guard([&] {
      auto t = std::make_shared<ServiceType>();
      t->name = type;
      t->library = typesupport_library(type, "rosidl_typesupport_cpp");
      t->type_support = rclcpp::get_service_typesupport_handle(
        type, "rosidl_typesupport_cpp", *t->library);
      t->request = req;
      t->response = res;
      return t;
    });
  return self;
}

VALUE st_name(VALUE self) {return to_rb(ST::ref(self).name);}

// Node factories

VALUE n_create_service(VALUE self, VALUE type, VALUE name, VALUE qos, VALUE group, VALUE callback)
{
  auto base = node_base_interface(self);
  auto services = with_node(self, [](const auto & node) {return node->get_node_services_interface();});
  auto g = to_callback_group(group);
  auto t = ST::ptr(type);
  auto n = to_str(name);
  const auto & q = Q::ref(qos);
  auto cb = make_callback(callback);
  return S::wrap(guard([&] {
      auto service = std::make_shared<Service>(base->get_shared_rcl_node_handle(), n, t, q, cb);
      services->add_service(service, g);
      return service;
    }));
}

VALUE n_create_client(VALUE self, VALUE type, VALUE name, VALUE qos, VALUE group)
{
  auto base = node_base_interface(self);
  auto graph = with_node(self, [](const auto & node) {return node->get_node_graph_interface();});
  auto services = with_node(self, [](const auto & node) {return node->get_node_services_interface();});
  auto g = to_callback_group(group);
  auto t = ST::ptr(type);
  auto n = to_str(name);
  const auto & q = Q::ref(qos);
  return C::wrap(guard([&] {
      auto client = std::make_shared<Client>(base.get(), graph, n, t, q);
      services->add_client(client, g);
      return client;
    }));
}

// Service

VALUE s_service_name(VALUE self) {return rb_utf8_str_new_cstr(S::ref(self).get_service_name());}

VALUE s_take_request(VALUE self)
{
  auto & s = S::ref(self);
  void * data;
  VALUE holder = new_message_buffer(s.type()->request->members, &data);
  rmw_request_id_t header{};
  if (!guard([&] {return s.take_type_erased_request(data, header);})) {return Qnil;}
  VALUE out = rb_ary_new_from_args(
    2, header_to_rb(header), message_to_hash(s.type()->request->members, data));
  RB_GC_GUARD(holder);
  return out;
}

VALUE s_send_response(VALUE self, VALUE header, VALUE response)
{
  auto & s = S::ref(self);
  auto id = header_from_rb(header);
  void * data;
  VALUE holder = new_message_buffer(s.type()->response->members, &data);
  message_from_hash(s.type()->response->members, data, response);
  guard([&] {s.send_response(id, data);});
  RB_GC_GUARD(holder);
  return Qnil;
}

VALUE s_request_subscription_actual_qos(VALUE self)
{
  auto & s = S::ref(self);
  return Q::wrap(guard([&] {return s.get_request_subscription_actual_qos();}));
}

VALUE s_response_publisher_actual_qos(VALUE self)
{
  auto & s = S::ref(self);
  return Q::wrap(guard([&] {return s.get_response_publisher_actual_qos();}));
}

// Client

VALUE c_service_name(VALUE self) {return rb_utf8_str_new_cstr(C::ref(self).get_service_name());}

VALUE c_service_is_ready(VALUE self)
{
  auto & c = C::ref(self);
  return to_rb(guard([&] {return c.service_is_ready();}));
}

// ClientBase::wait_for_service in slices, interruptible and ending on shutdown.
VALUE wait_for_service(
  const std::shared_ptr<rclcpp::ClientBase> & c, const std::function<bool()> & context_valid,
  VALUE timeout)
{
  auto limit = NIL_P(timeout) ? std::chrono::nanoseconds(-1) : to_nanoseconds(timeout);
  return to_rb(guard([&] {
      std::atomic<bool> stop{false};
      auto deadline = std::chrono::steady_clock::now() + limit;
      return without_gvl([&] {
               constexpr auto slice = std::chrono::milliseconds(50);
               while (!stop) {
                 auto left = deadline - std::chrono::steady_clock::now();
                 bool forever = limit.count() < 0;
                 auto step = forever ? slice : std::min<std::chrono::nanoseconds>(slice, left);
                 if (c->wait_for_service(std::max(step, std::chrono::nanoseconds(0)))) {return true;}
                 if (!context_valid() ||
                 (!forever && std::chrono::steady_clock::now() >= deadline))
                 {
                   return false;
                 }
               }
               return false;
             },
             [](void * flag) {*static_cast<std::atomic<bool> *>(flag) = true;}, &stop);
    }));
}

VALUE c_wait_for_service(VALUE self, VALUE timeout)
{
  auto c = C::ptr(self);
  return wait_for_service(c, [c] {return c->context_valid();}, timeout);
}

VALUE c_async_send_request(VALUE self, VALUE request, VALUE callback)
{
  auto & c = C::ref(self);
  void * data;
  VALUE holder = new_message_buffer(c.type()->request->members, &data);
  message_from_hash(c.type()->request->members, data, request);
  auto cb = NIL_P(callback) ? CallbackPtr() : make_callback(callback);
  VALUE future = F::wrap(guard([&] {return c.async_send_request(data, cb);}));
  RB_GC_GUARD(holder);
  return future;
}

VALUE c_take_response(VALUE self)
{
  auto & c = C::ref(self);
  void * data;
  VALUE holder = new_message_buffer(c.type()->response->members, &data);
  rmw_request_id_t header{};
  if (!guard([&] {return c.take_type_erased_response(data, header);})) {return Qnil;}
  VALUE out = rb_ary_new_from_args(
    2, header_to_rb(header), message_to_hash(c.type()->response->members, data));
  RB_GC_GUARD(holder);
  return out;
}

VALUE c_remove_pending_request(VALUE self, VALUE id)
{
  return to_rb(C::ref(self).remove_pending_request(NUM2LL(id)));
}

VALUE c_prune_pending_requests(VALUE self) {return SIZET2NUM(C::ref(self).prune_pending_requests());}

VALUE c_prune_requests_older_than(VALUE self, VALUE time, VALUE pruned)
{
  auto & c = C::ref(self);
  std::vector<int64_t> ids;
  auto count = c.prune_requests_older_than(to_time_point(time), NIL_P(pruned) ? nullptr : &ids);
  for (auto id : ids) {rb_ary_push(pruned, LL2NUM(id));}
  return SIZET2NUM(count);
}

VALUE c_request_publisher_actual_qos(VALUE self)
{
  auto & c = C::ref(self);
  return Q::wrap(guard([&] {return c.get_request_publisher_actual_qos();}));
}

VALUE c_response_subscription_actual_qos(VALUE self)
{
  auto & c = C::ref(self);
  return Q::wrap(guard([&] {return c.get_response_subscription_actual_qos();}));
}

// Future

VALUE f_get(VALUE self)
{
  auto h = F::ptr(self);
  guard([&] {wait_future(*h);});
  VALUE value = Qnil;
  guard([&] {value = h->value();});
  return value;
}

VALUE f_wait(VALUE self)
{
  auto h = F::ptr(self);
  guard([&] {wait_future(*h);});
  return Qnil;
}

VALUE f_wait_for(VALUE self, VALUE timeout)
{
  auto h = F::ptr(self);
  auto ns = to_nanoseconds(timeout);
  return status_to_rb(guard([&] {return wait_future(*h, ns);}));
}

VALUE f_wait_until(VALUE self, VALUE time)
{
  auto h = F::ptr(self);
  auto ns = std::chrono::duration_cast<std::chrono::nanoseconds>(
    to_time_point(time) - std::chrono::system_clock::now());
  return status_to_rb(guard([&] {
      return wait_future(*h, std::max(ns, std::chrono::nanoseconds(0)));
    }));
}

VALUE f_valid(VALUE self) {return to_rb(F::ref(self).valid());}
VALUE f_request_id(VALUE self) {return LL2NUM(F::ref(self).request_id);}

const EnumName<rclcpp::FutureReturnCode> kReturnCodes[] = {
  {"success", rclcpp::FutureReturnCode::SUCCESS},
  {"interrupted", rclcpp::FutureReturnCode::INTERRUPTED},
  {"timeout", rclcpp::FutureReturnCode::TIMEOUT}};

VALUE m_spin_until_future_complete(VALUE, VALUE node, VALUE future, VALUE timeout)
{
  auto n = node_base_interface(node);
  auto f = to_future_ref(future);
  auto limit = NIL_P(timeout) ? std::chrono::nanoseconds(-1) : to_nanoseconds(timeout);
  auto executor = std::make_shared<rclcpp::executors::SingleThreadedExecutor>();
  guard([&] {executor->add_node(n);});
  auto code = rclcpp::FutureReturnCode::INTERRUPTED;
  spin_executor(executor, [&](rclcpp::Executor & e) {code = e.spin_until_future_complete(f, limit);});
  return to_rb(code);
}

// GenericClient (rclcpp::GenericClient with the runtime service type).
struct GenericClientHandle
{
  std::shared_ptr<rclcpp::GenericClient> client;
  std::shared_ptr<ServiceType> type;
  rclcpp::Context::SharedPtr context;
};

using GCH = Wrap<GenericClientHandle>;

}  // namespace

rclcpp::ClientBase::SharedPtr to_client_base(VALUE client)
{
  if (rb_typeddata_is_kind_of(client, &GCH::type)) {return GCH::ref(client).client;}
  return C::ptr(client);
}

rclcpp::ServiceBase::SharedPtr to_service_base(VALUE service) {return S::ptr(service);}

namespace
{

VALUE n_create_generic_client(VALUE self, VALUE name, VALUE type, VALUE qos, VALUE group)
{
  auto & node = N::ref(self);
  auto n = to_str(name);
  auto t = ST::ptr(type);
  const auto & q = Q::ref(qos);
  auto g = to_callback_group(group);
  return GCH::wrap(guard([&] {
      auto h = std::make_shared<GenericClientHandle>();
      h->client = node.create_generic_client(n, t->name, q, g);
      h->type = t;
      h->context = node.get_node_base_interface()->get_context();
      return h;
    }));
}

VALUE gc_service_name(VALUE self) {return rb_utf8_str_new_cstr(GCH::ref(self).client->get_service_name());}

VALUE gc_service_is_ready(VALUE self)
{
  auto c = GCH::ref(self).client;
  return to_rb(guard([&] {return c->service_is_ready();}));
}

VALUE gc_wait_for_service(VALUE self, VALUE timeout)
{
  auto & h = GCH::ref(self);
  auto ctx = h.context;
  return wait_for_service(h.client, [ctx] {return ctx->is_valid();}, timeout);
}

VALUE gc_async_send_request(VALUE self, VALUE request)
{
  auto & h = GCH::ref(self);
  void * data;
  VALUE holder = new_message_buffer(h.type->request->members, &data);
  message_from_hash(h.type->request->members, data, request);
  auto future = guard([&] {
      auto f = h.client->async_send_request(data);
      auto handle = response_future(f.future.share(), f.request_id, h.type);
      // The response's deleter uses the rclcpp::GenericClient (captures this).
      handle->keep_alive = h.client;
      return handle;
    });
  RB_GC_GUARD(holder);
  return F::wrap(future);
}

VALUE gc_take_response(VALUE self)
{
  auto & h = GCH::ref(self);
  void * data;
  VALUE holder = new_message_buffer(h.type->response->members, &data);
  rmw_request_id_t header{};
  if (!guard([&] {return h.client->take_response(data, header);})) {return Qnil;}
  VALUE out = rb_ary_new_from_args(
    2, header_to_rb(header), message_to_hash(h.type->response->members, data));
  RB_GC_GUARD(holder);
  return out;
}

VALUE gc_remove_pending_request(VALUE self, VALUE id)
{
  auto c = GCH::ref(self).client;
  auto i = NUM2LL(id);
  return to_rb(guard([&] {return c->remove_pending_request(i);}));
}

VALUE gc_prune_pending_requests(VALUE self)
{
  auto c = GCH::ref(self).client;
  return SIZET2NUM(guard([&] {return c->prune_pending_requests();}));
}

VALUE gc_prune_requests_older_than(VALUE self, VALUE time, VALUE pruned)
{
  auto c = GCH::ref(self).client;
  auto t = to_time_point(time);
  std::vector<int64_t> ids;
  auto count = guard([&] {return c->prune_requests_older_than(t, NIL_P(pruned) ? nullptr : &ids);});
  for (auto id : ids) {rb_ary_push(pruned, LL2NUM(id));}
  return SIZET2NUM(count);
}

// configure_introspection

const EnumName<rcl_service_introspection_state_t> kIntrospection[] = {
  {"off", RCL_SERVICE_INTROSPECTION_OFF},
  {"metadata", RCL_SERVICE_INTROSPECTION_METADATA},
  {"contents", RCL_SERVICE_INTROSPECTION_CONTENTS}};

template<class W>
VALUE configure_introspection(VALUE self, VALUE clock, VALUE qos, VALUE state)
{
  auto & x = W::ref(self);
  auto c = Wrap<rclcpp::Clock>::ptr(clock);
  const auto & q = Q::ref(qos);
  auto st = to_enum(kIntrospection, state, "introspection state");
  guard([&] {x.configure_introspection(c, q, st);});
  return Qnil;
}

// on_new_request / on_new_response (rmw listener callbacks, run asynchronously)

VALUE on_new_response(VALUE self, VALUE callback)
{
  auto c = to_client_base(self);
  if (NIL_P(callback)) {
    guard([&] {c->clear_on_new_response_callback();});
  } else {
    auto cb = async_count_callback(callback);
    guard([&] {c->set_on_new_response_callback(cb);});
  }
  return Qnil;
}

VALUE on_new_request(VALUE self, VALUE callback)
{
  auto & s = S::ref(self);
  if (NIL_P(callback)) {
    guard([&] {s.clear_on_new_request_callback();});
  } else {
    auto cb = async_count_callback(callback);
    guard([&] {s.set_on_new_request_callback(cb);});
  }
  return Qnil;
}

}  // namespace

FutureRef to_future_ref(VALUE future) {return FutureRef{F::ptr(future)};}

VALUE to_rb(rclcpp::FutureReturnCode code) {return to_sym(kReturnCodes, code);}

VALUE wrap_future(std::shared_ptr<FutureHandle> future) {return F::wrap(std::move(future));}

void init_service()
{
  VALUE st = ST::define("ServiceType");
  rb_define_method(st, "initialize", RUBY_METHOD_FUNC(st_initialize), 3);
  rb_define_method(st, "name", RUBY_METHOD_FUNC(st_name), 0);

  VALUE n = mNodeMethods;
  rb_define_private_method(n, "native_create_service", RUBY_METHOD_FUNC(n_create_service), 5);
  rb_define_private_method(n, "native_create_client", RUBY_METHOD_FUNC(n_create_client), 4);

  VALUE s = S::define("Service");
  rb_undef_alloc_func(s);
  rb_define_method(s, "service_name", RUBY_METHOD_FUNC(s_service_name), 0);
  rb_define_private_method(s, "native_take_request", RUBY_METHOD_FUNC(s_take_request), 0);
  rb_define_private_method(s, "native_send_response", RUBY_METHOD_FUNC(s_send_response), 2);
  rb_define_method(s, "request_subscription_actual_qos",
                   RUBY_METHOD_FUNC(s_request_subscription_actual_qos), 0);
  rb_define_method(s, "response_publisher_actual_qos",
                   RUBY_METHOD_FUNC(s_response_publisher_actual_qos), 0);

  VALUE c = C::define("Client");
  rb_undef_alloc_func(c);
  rb_define_method(c, "service_name", RUBY_METHOD_FUNC(c_service_name), 0);
  rb_define_method(c, "service_is_ready?", RUBY_METHOD_FUNC(c_service_is_ready), 0);
  rb_define_private_method(c, "native_wait_for_service", RUBY_METHOD_FUNC(c_wait_for_service), 1);
  rb_define_private_method(c, "native_async_send_request", RUBY_METHOD_FUNC(c_async_send_request), 2);
  rb_define_private_method(c, "native_take_response", RUBY_METHOD_FUNC(c_take_response), 0);
  rb_define_method(c, "remove_pending_request", RUBY_METHOD_FUNC(c_remove_pending_request), 1);
  rb_define_method(c, "prune_pending_requests", RUBY_METHOD_FUNC(c_prune_pending_requests), 0);
  rb_define_private_method(c, "native_prune_requests_older_than",
                           RUBY_METHOD_FUNC(c_prune_requests_older_than), 2);
  rb_define_method(c, "request_publisher_actual_qos",
                   RUBY_METHOD_FUNC(c_request_publisher_actual_qos), 0);
  rb_define_method(c, "response_subscription_actual_qos",
                   RUBY_METHOD_FUNC(c_response_subscription_actual_qos), 0);

  VALUE f = F::define("Future");
  rb_undef_alloc_func(f);
  rb_define_private_method(f, "native_get", RUBY_METHOD_FUNC(f_get), 0);
  rb_define_method(f, "wait", RUBY_METHOD_FUNC(f_wait), 0);
  rb_define_method(f, "wait_for", RUBY_METHOD_FUNC(f_wait_for), 1);
  rb_define_method(f, "wait_until", RUBY_METHOD_FUNC(f_wait_until), 1);
  rb_define_method(f, "valid?", RUBY_METHOD_FUNC(f_valid), 0);
  rb_define_method(f, "request_id", RUBY_METHOD_FUNC(f_request_id), 0);

  rb_define_private_method(s, "native_on_new_request", RUBY_METHOD_FUNC(on_new_request), 1);
  rb_define_method(s, "configure_introspection", RUBY_METHOD_FUNC(configure_introspection<S>), 3);
  rb_define_method(c, "configure_introspection", RUBY_METHOD_FUNC(configure_introspection<C>), 3);
  rb_define_private_method(c, "native_on_new_response", RUBY_METHOD_FUNC(on_new_response), 1);
  // rclcpp::Node only (rclcpp_lifecycle::LifecycleNode has no create_generic_client).
  rb_define_private_method(N::klass, "native_create_generic_client",
                           RUBY_METHOD_FUNC(n_create_generic_client), 4);

  VALUE g = GCH::define("GenericClient");
  rb_undef_alloc_func(g);
  rb_define_method(g, "service_name", RUBY_METHOD_FUNC(gc_service_name), 0);
  rb_define_method(g, "service_is_ready?", RUBY_METHOD_FUNC(gc_service_is_ready), 0);
  rb_define_private_method(g, "native_wait_for_service", RUBY_METHOD_FUNC(gc_wait_for_service), 1);
  rb_define_private_method(g, "native_async_send_request", RUBY_METHOD_FUNC(gc_async_send_request), 1);
  rb_define_private_method(g, "native_take_response", RUBY_METHOD_FUNC(gc_take_response), 0);
  rb_define_method(g, "remove_pending_request", RUBY_METHOD_FUNC(gc_remove_pending_request), 1);
  rb_define_method(g, "prune_pending_requests", RUBY_METHOD_FUNC(gc_prune_pending_requests), 0);
  rb_define_private_method(g, "native_prune_requests_older_than",
                           RUBY_METHOD_FUNC(gc_prune_requests_older_than), 2);
  rb_define_private_method(g, "native_on_new_response", RUBY_METHOD_FUNC(on_new_response), 1);

  rb_define_module_function(mRbROS2, "native_spin_until_future_complete",
                            RUBY_METHOD_FUNC(m_spin_until_future_complete), 3);
}

}  // namespace rbros2
