// rclcpp_components bindings: ComponentManager, ComponentManagerIsolated,
// NodeFactory and NodeInstanceWrapper.
//
// ComponentManager is an rclcpp::Node, so its Ruby class is a subclass of
// RbROS2::Node (its TypedData type is a child of the Node type). The virtual
// functions of ComponentManager and NodeFactory are overridden by native
// subclasses that call the Ruby object through a dispatcher proc, like
// lifecycle.cpp: the proc finds the object in a weak registry (by the address
// of the C++ object) and answers nil when the object is gone or its class
// does not override the method, so that the C++ base implementation runs.
// Factories of C++ components (class_loader) are called directly.
#include "rbros2.hpp"

#include <rclcpp/experimental/executors/events_executor/events_executor.hpp>
#include <rclcpp_components/component_manager.hpp>
#include <rclcpp_components/component_manager_isolated.hpp>
#include <rclcpp_components/node_factory.hpp>
#include <rclcpp_components/node_instance_wrapper.hpp>

#include <map>
#include <mutex>
#include <set>
#include <thread>

namespace rbros2
{
namespace
{

namespace rc = rclcpp_components;
namespace ni = rclcpp::node_interfaces;

using CM = rc::ComponentManager;
using Resource = CM::ComponentResource;
using LoadNode = CM::LoadNode;
using UnloadNode = CM::UnloadNode;
using ListNodes = CM::ListNodes;
using Header = std::shared_ptr<rmw_request_id_t>;
using N = Wrap<rclcpp::Node>;
using NO = Wrap<rclcpp::NodeOptions>;
using E = Wrap<rclcpp::Executor>;
using NF = Wrap<rc::NodeFactory>;
using NIW = Wrap<rc::NodeInstanceWrapper>;
using Base = Wrap<ni::NodeBaseInterface>;

constexpr const char * kLoadRequest = "composition_interfaces/srv/LoadNode_Request";
constexpr const char * kLoadResponse = "composition_interfaces/srv/LoadNode_Response";
constexpr const char * kUnloadRequest = "composition_interfaces/srv/UnloadNode_Request";
constexpr const char * kUnloadResponse = "composition_interfaces/srv/UnloadNode_Response";
constexpr const char * kListRequest = "composition_interfaces/srv/ListNodes_Request";
constexpr const char * kListResponse = "composition_interfaces/srv/ListNodes_Response";

// Registry key of a native object.
VALUE key_of(const void * object) {return ULL2NUM(reinterpret_cast<uintptr_t>(object));}

// Calls method(*args) on the Ruby object registered for `object` through the
// dispatcher proc, which returns nil (object gone or method not overridden),
// [result] or [nil, message, component_manager_exception?] for a
// StandardError raised by the method. on_result runs with the result (GVL
// held). Returns false when not handled; throws ComponentManagerException or
// std::runtime_error for a Ruby error, like a C++ override throwing.
template<class F>
bool dispatch(
  const CallbackPtr & dispatcher, const void * object, const char * method,
  const std::function<VALUE()> & args, F && on_result)
{
  bool handled = false;
  bool failed = false;
  bool manager_error = false;
  std::string error;
  (*dispatcher)([&] {
      VALUE a = args ? args() : rb_ary_new();
      return rb_ary_new_from_args(3, key_of(object), ID2SYM(rb_intern(method)), a);
    }, [&](VALUE result) {
      if (NIL_P(result)) {return;}
      handled = true;
      if (RARRAY_LEN(result) == 3) {
        failed = true;
        error = to_str(rb_ary_entry(result, 1));
        manager_error = RTEST(rb_ary_entry(result, 2));
      } else {
        on_result(rb_ary_entry(result, 0));
      }
    });
  if (manager_error) {throw rc::ComponentManagerException(error);}
  if (failed) {throw std::runtime_error(error);}
  return handled;
}

// Node instances created from Ruby nodes: the C++ node and a GC guard of the
// Ruby node, so that the Ruby object (and its overridden methods) lives as
// long as the wrapper. Their addresses identify them in node_instance.
std::mutex ruby_nodes_mutex;
std::set<const void *> ruby_nodes;

struct RubyNode
{
  RubyNode(CallbackPtr o, std::shared_ptr<void> n, ni::NodeBaseInterface::SharedPtr b)
  : object(std::move(o)), node(std::move(n)), base(std::move(b))
  {
    std::lock_guard<std::mutex> lock(ruby_nodes_mutex);
    ruby_nodes.insert(this);
  }

  ~RubyNode()
  {
    std::lock_guard<std::mutex> lock(ruby_nodes_mutex);
    ruby_nodes.erase(this);
  }

  RubyNode(const RubyNode &) = delete;
  RubyNode & operator=(const RubyNode &) = delete;

  CallbackPtr object;
  std::shared_ptr<void> node;
  ni::NodeBaseInterface::SharedPtr base;
};

// Opaque node instance of a C++ component (NodeInstanceWrapper::get_node_instance).
struct NodeInstance
{
  std::shared_ptr<void> instance;
};

// NodeFactory implemented by a Ruby object (create_node_instance).
class NativeNodeFactory : public rc::NodeFactory
{
public:
  explicit NativeNodeFactory(CallbackPtr dispatcher)
  : dispatcher_(std::move(dispatcher)) {}

  rc::NodeInstanceWrapper create_node_instance(const rclcpp::NodeOptions & options) override
  {
    rc::NodeInstanceWrapper out;
    bool handled = dispatch(
      dispatcher_, this, "create_node_instance",
      [&] {return rb_ary_new_from_args(1, NO::wrap(options));},
      [&](VALUE value) {out = NIW::ref(value);});
    if (!handled) {throw std::runtime_error("the Ruby NodeFactory object no longer exists");}
    return out;
  }

private:
  CallbackPtr dispatcher_;
};

// Factory returned by Ruby to C++: a Ruby factory is kept alive (GC guard)
// while C++ holds it.
std::shared_ptr<rc::NodeFactory> factory_from_rb(VALUE value)
{
  if (NIL_P(value)) {return nullptr;}
  auto factory = NF::ptr(value);
  if (!factory || !dynamic_cast<NativeNodeFactory *>(factory.get())) {return factory;}
  auto keep = make_callback(value);
  return std::shared_ptr<rc::NodeFactory>(
    factory.get(), [factory, keep](rc::NodeFactory *) mutable {
      factory.reset();
      keep.reset();
    });
}

VALUE resource_to_rb(const Resource & resource)
{
  return rb_assoc_new(to_rb(resource.first), to_rb(resource.second));
}

Resource resource_from_rb(VALUE value)
{
  VALUE pair = rb_Array(value);
  if (RARRAY_LEN(pair) != 2) {rb_raise(rb_eArgError, "component resource must be [class_name, path]");}
  VALUE name = rb_ary_entry(pair, 0);
  VALUE path = rb_ary_entry(pair, 1);
  return {to_str(name), to_str(path)};
}

VALUE resources_to_rb(const std::vector<Resource> & resources)
{
  VALUE out = rb_ary_new_capa(static_cast<long>(resources.size()));
  for (const auto & r : resources) {rb_ary_push(out, resource_to_rb(r));}
  return out;
}

std::vector<Resource> resources_from_rb(VALUE value)
{
  VALUE array = rb_Array(value);
  std::vector<Resource> out;
  for (long i = 0; i < RARRAY_LEN(array); ++i) {out.push_back(resource_from_rb(rb_ary_entry(array, i)));}
  return out;
}

VALUE header_or_nil(const Header & header) {return header ? header_to_rb(*header) : Qnil;}

// Base-class implementations of a native ComponentManager, called by the
// Ruby base methods (super).
struct ManagerHooks
{
  virtual ~ManagerHooks() = default;
  virtual std::vector<Resource> base_get_component_resources(
    const std::string & package_name, const std::string & resource_index) const = 0;
  virtual std::shared_ptr<rc::NodeFactory> base_create_component_factory(const Resource & r) = 0;
  virtual rclcpp::NodeOptions base_create_node_options(
    const std::shared_ptr<LoadNode::Request> & request) = 0;
  virtual void base_add_node_to_executor(uint64_t node_id) = 0;
  virtual void base_remove_node_from_executor(uint64_t node_id) = 0;
  virtual void base_on_load_node(
    const Header & header, const std::shared_ptr<LoadNode::Request> & request,
    const std::shared_ptr<LoadNode::Response> & response) = 0;
  virtual void base_on_unload_node(
    const Header & header, const std::shared_ptr<UnloadNode::Request> & request,
    const std::shared_ptr<UnloadNode::Response> & response) = 0;
  virtual void base_on_list_nodes(
    const Header & header, const std::shared_ptr<ListNodes::Request> & request,
    const std::shared_ptr<ListNodes::Response> & response) = 0;
  virtual std::map<uint64_t, rc::NodeInstanceWrapper> node_wrappers() const = 0;
  virtual bool isolated() const = 0;
};

// ComponentManager (or ComponentManagerIsolated<ExecutorT>) calling the
// methods of the Ruby object.
template<class Manager>
class NativeManager : public Manager, public ManagerHooks
{
public:
  NativeManager(
    std::weak_ptr<rclcpp::Executor> executor, const std::string & name,
    const rclcpp::NodeOptions & options, CallbackPtr dispatcher)
  : Manager(std::move(executor), name, options), dispatcher_(std::move(dispatcher)) {}

  std::vector<Resource> get_component_resources(
    const std::string & package_name, const std::string & resource_index) const override
  {
    std::vector<Resource> out;
    if (call(
        "get_component_resources",
        [&] {return rb_assoc_new(to_rb(package_name), to_rb(resource_index));},
        [&](VALUE value) {out = resources_from_rb(value);}))
    {
      return out;
    }
    return Manager::get_component_resources(package_name, resource_index);
  }

  std::shared_ptr<rc::NodeFactory> create_component_factory(const Resource & resource) override
  {
    std::shared_ptr<rc::NodeFactory> out;
    if (call(
        "create_component_factory", [&] {return rb_ary_new_from_args(1, resource_to_rb(resource));},
        [&](VALUE value) {out = factory_from_rb(value);}))
    {
      return out;
    }
    return Manager::create_component_factory(resource);
  }

  // ManagerHooks

  std::vector<Resource> base_get_component_resources(
    const std::string & package_name, const std::string & resource_index) const override
  {
    return Manager::get_component_resources(package_name, resource_index);
  }

  std::shared_ptr<rc::NodeFactory> base_create_component_factory(const Resource & r) override
  {
    return Manager::create_component_factory(r);
  }

  rclcpp::NodeOptions base_create_node_options(
    const std::shared_ptr<LoadNode::Request> & request) override
  {
    return Manager::create_node_options(request);
  }

  void base_add_node_to_executor(uint64_t node_id) override
  {
    Manager::add_node_to_executor(node_id);
  }

  void base_remove_node_from_executor(uint64_t node_id) override
  {
    Manager::remove_node_from_executor(node_id);
  }

  void base_on_load_node(
    const Header & header, const std::shared_ptr<LoadNode::Request> & request,
    const std::shared_ptr<LoadNode::Response> & response) override
  {
    Manager::on_load_node(header, request, response);
  }

  void base_on_unload_node(
    const Header & header, const std::shared_ptr<UnloadNode::Request> & request,
    const std::shared_ptr<UnloadNode::Response> & response) override
  {
    Manager::on_unload_node(header, request, response);
  }

  void base_on_list_nodes(
    const Header & header, const std::shared_ptr<ListNodes::Request> & request,
    const std::shared_ptr<ListNodes::Response> & response) override
  {
    Manager::on_list_nodes(header, request, response);
  }

  std::map<uint64_t, rc::NodeInstanceWrapper> node_wrappers() const override
  {
    return this->node_wrappers_;
  }

  bool isolated() const override {return !std::is_same_v<Manager, CM>;}

protected:
  rclcpp::NodeOptions create_node_options(const std::shared_ptr<LoadNode::Request> request)
  override
  {
    rclcpp::NodeOptions out;
    if (call(
        "create_node_options",
        [&] {return rb_ary_new_from_args(1, struct_to_hash(kLoadRequest, *request));},
        [&](VALUE value) {out = NO::ref(value);}))
    {
      return out;
    }
    return Manager::create_node_options(request);
  }

  void add_node_to_executor(uint64_t node_id) override
  {
    if (!call("add_node_to_executor", id_args(node_id), ignore)) {
      Manager::add_node_to_executor(node_id);
    }
  }

  void remove_node_from_executor(uint64_t node_id) override
  {
    if (!call("remove_node_from_executor", id_args(node_id), ignore)) {
      Manager::remove_node_from_executor(node_id);
    }
  }

  void on_load_node(
    const Header header, const std::shared_ptr<LoadNode::Request> request,
    std::shared_ptr<LoadNode::Response> response) override
  {
    if (!call_service("on_load_node", kLoadRequest, kLoadResponse, header, *request, *response)) {
      Manager::on_load_node(header, request, response);
    }
  }

  void on_unload_node(
    const Header header, const std::shared_ptr<UnloadNode::Request> request,
    std::shared_ptr<UnloadNode::Response> response) override
  {
    if (!call_service(
        "on_unload_node", kUnloadRequest, kUnloadResponse, header, *request, *response))
    {
      Manager::on_unload_node(header, request, response);
    }
  }

  void on_list_nodes(
    const Header header, const std::shared_ptr<ListNodes::Request> request,
    std::shared_ptr<ListNodes::Response> response) override
  {
    if (!call_service("on_list_nodes", kListRequest, kListResponse, header, *request, *response)) {
      Manager::on_list_nodes(header, request, response);
    }
  }

private:
  static void ignore(VALUE) {}

  static std::function<VALUE()> id_args(uint64_t node_id)
  {
    return [node_id] {return rb_ary_new_from_args(1, ULL2NUM(node_id));};
  }

  template<class F>
  bool call(const char * method, const std::function<VALUE()> & args, F && on_result) const
  {
    return dispatch(dispatcher_, static_cast<const void *>(this), method, args, on_result);
  }

  // Service callback: (request_header, request, response) -> response Hash.
  template<class Request, class Response>
  bool call_service(
    const char * method, const char * request_type, const char * response_type,
    const Header & header, const Request & request, Response & response)
  {
    return call(
      method, [&] {
        return rb_ary_new_from_args(
          3, header_or_nil(header), struct_to_hash(request_type, request),
          struct_to_hash(response_type, response));
      }, [&](VALUE value) {response = struct_from_hash<Response>(response_type, value);});
  }

  CallbackPtr dispatcher_;
};

// Set by an end proc: objects freed while Ruby exits are not destroyed.
bool exiting = false;

// Ruby class of ComponentManager objects: a child type of the Node type
// (with_node, Node bindings) whose free function destroys isolated managers
// on another thread, since their destructor joins component threads that may
// wait for the GVL held by the GC. While Ruby exits they are left alone (the
// component threads still run, and class_loader is being torn down).
void manager_free(void * p)
{
  FreeScope scope;
  auto * node = static_cast<std::shared_ptr<rclcpp::Node> *>(p);
  auto * hooks = dynamic_cast<ManagerHooks *>(node->get());
  if (hooks && hooks->isolated()) {
    if (exiting) {
      new std::shared_ptr<rclcpp::Node>(std::move(*node));  // NOLINT: intentionally leaked
    } else {
      std::thread([n = std::move(*node)]() mutable {n.reset();}).detach();
    }
  }
  delete node;
}

const rb_data_type_t manager_type = {
  "RbROS2::Components::ComponentManager",
  {nullptr, manager_free, N::dsize, nullptr, {nullptr}}, &N::type, nullptr,
  RUBY_TYPED_FREE_IMMEDIATELY};

VALUE manager_alloc(VALUE klass)
{
  return TypedData_Wrap_Struct(klass, &manager_type, new std::shared_ptr<rclcpp::Node>());
}

CM & manager(VALUE self)
{
  auto * m = dynamic_cast<CM *>(&N::ref(self));
  if (!m) {rb_raise(eError, "not an RbROS2 component manager");}
  return *m;
}

ManagerHooks & hooks(VALUE self)
{
  auto * h = dynamic_cast<ManagerHooks *>(&N::ref(self));
  if (!h) {rb_raise(eError, "not an RbROS2 component manager");}
  return *h;
}

std::weak_ptr<rclcpp::Executor> to_weak_executor(VALUE executor)
{
  if (NIL_P(executor)) {return {};}
  E::ref(executor);
  return E::ptr(executor);
}

enum class ManagerKind {Plain, SingleThreaded, MultiThreaded, StaticSingleThreaded, Events};

const EnumName<ManagerKind> kKinds[] = {
  {"plain", ManagerKind::Plain},
  {"single_threaded", ManagerKind::SingleThreaded},
  {"multi_threaded", ManagerKind::MultiThreaded},
  {"static_single_threaded", ManagerKind::StaticSingleThreaded},
  {"events", ManagerKind::Events}};

template<class Manager>
std::shared_ptr<rclcpp::Node> make_manager(
  std::weak_ptr<rclcpp::Executor> executor, const std::string & name,
  const rclcpp::NodeOptions & options, CallbackPtr dispatcher, const void *& key)
{
  auto m = std::make_shared<NativeManager<Manager>>(
    std::move(executor), name, options, std::move(dispatcher));
  key = m.get();
  return m;
}

template<class ExecutorT>
using Isolated = rc::ComponentManagerIsolated<ExecutorT>;

// ComponentManager

VALUE cm_initialize(
  VALUE self, VALUE kind, VALUE executor, VALUE name, VALUE options, VALUE dispatcher)
{
  auto k = to_enum(kKinds, kind, "component manager kind");
  auto e = to_weak_executor(executor);
  auto n = to_str(name);
  // ComponentManager's default options: no parameter services and events.
  auto o = NIL_P(options) ?
    rclcpp::NodeOptions().start_parameter_services(false).start_parameter_event_publisher(false) :
    NO::ref(options);
  auto d = make_callback(dispatcher);
  const void * key = nullptr;
  N::ptr(self) = guard([&] {
      using namespace rclcpp::executors;  // NOLINT
      using rclcpp::experimental::executors::EventsExecutor;
      switch (k) {
        case ManagerKind::SingleThreaded:
          return make_manager<Isolated<SingleThreadedExecutor>>(e, n, o, d, key);
        case ManagerKind::MultiThreaded:
          return make_manager<Isolated<MultiThreadedExecutor>>(e, n, o, d, key);
        case ManagerKind::StaticSingleThreaded:
          return make_manager<Isolated<StaticSingleThreadedExecutor>>(e, n, o, d, key);
        case ManagerKind::Events:
          return make_manager<Isolated<EventsExecutor>>(e, n, o, d, key);
        case ManagerKind::Plain:
          break;
      }
      return make_manager<CM>(e, n, o, d, key);
    });
  return key_of(key);
}

VALUE cm_set_executor(VALUE self, VALUE executor)
{
  auto & m = manager(self);
  auto e = to_weak_executor(executor);
  guard([&] {m.set_executor(e);});
  return executor;
}

VALUE cm_base_get_component_resources(VALUE self, VALUE package_name, VALUE resource_index)
{
  auto & h = hooks(self);
  auto p = to_str(package_name);
  auto i = to_str(resource_index);
  return resources_to_rb(guard([&] {return h.base_get_component_resources(p, i);}));
}

VALUE cm_base_create_component_factory(VALUE self, VALUE resource)
{
  auto & h = hooks(self);
  auto r = resource_from_rb(resource);
  auto factory = guard([&] {return h.base_create_component_factory(r);});
  return factory ? NF::wrap(factory) : Qnil;
}

VALUE cm_base_create_node_options(VALUE self, VALUE request)
{
  auto & h = hooks(self);
  auto r = std::make_shared<LoadNode::Request>(
    struct_from_hash<LoadNode::Request>(kLoadRequest, request));
  return NO::wrap(guard([&] {return h.base_create_node_options(r);}));
}

// Runs f without the GVL: base implementations may join component threads
// (ComponentManagerIsolated) whose Ruby callbacks need the GVL.
template<class F>
void run_without_gvl(F && f)
{
  guard([&] {
      without_gvl([&] {
          f();
          return true;
        }, nullptr, nullptr);
    });
}

VALUE cm_base_add_node_to_executor(VALUE self, VALUE node_id)
{
  auto & h = hooks(self);
  auto id = NUM2ULL(node_id);
  run_without_gvl([&] {h.base_add_node_to_executor(id);});
  return Qnil;
}

VALUE cm_base_remove_node_from_executor(VALUE self, VALUE node_id)
{
  auto & h = hooks(self);
  auto id = NUM2ULL(node_id);
  run_without_gvl([&] {h.base_remove_node_from_executor(id);});
  return Qnil;
}

// Base service callback with Hash request / response; returns the response Hash.
template<class Srv, class F>
VALUE base_service(
  VALUE header, VALUE request, VALUE response, const char * request_type,
  const char * response_type, F && f)
{
  Header h = NIL_P(header) ? nullptr : std::make_shared<rmw_request_id_t>(header_from_rb(header));
  auto req = std::make_shared<typename Srv::Request>(
    struct_from_hash<typename Srv::Request>(request_type, request));
  auto res = std::make_shared<typename Srv::Response>(
    struct_from_hash<typename Srv::Response>(response_type, response));
  run_without_gvl([&] {f(h, req, res);});
  return struct_to_hash(response_type, *res);
}

VALUE cm_base_on_load_node(VALUE self, VALUE header, VALUE request, VALUE response)
{
  auto & h = hooks(self);
  return base_service<LoadNode>(
    header, request, response, kLoadRequest, kLoadResponse,
    [&](auto & hd, auto & req, auto & res) {h.base_on_load_node(hd, req, res);});
}

VALUE cm_base_on_unload_node(VALUE self, VALUE header, VALUE request, VALUE response)
{
  auto & h = hooks(self);
  return base_service<UnloadNode>(
    header, request, response, kUnloadRequest, kUnloadResponse,
    [&](auto & hd, auto & req, auto & res) {h.base_on_unload_node(hd, req, res);});
}

VALUE cm_base_on_list_nodes(VALUE self, VALUE header, VALUE request, VALUE response)
{
  auto & h = hooks(self);
  return base_service<ListNodes>(
    header, request, response, kListRequest, kListResponse,
    [&](auto & hd, auto & req, auto & res) {h.base_on_list_nodes(hd, req, res);});
}

VALUE cm_node_wrappers(VALUE self)
{
  auto & h = hooks(self);
  auto wrappers = guard([&] {return h.node_wrappers();});
  VALUE out = rb_hash_new();
  for (const auto & [id, wrapper] : wrappers) {rb_hash_aset(out, ULL2NUM(id), NIW::wrap(wrapper));}
  return out;
}

// NodeFactory

VALUE nf_initialize(VALUE self, VALUE dispatcher)
{
  auto d = make_callback(dispatcher);
  auto factory = guard([&] {return std::make_shared<NativeNodeFactory>(d);});
  NF::ptr(self) = factory;
  return key_of(factory.get());
}

VALUE nf_create_node_instance(VALUE self, VALUE options)
{
  auto & f = NF::ref(self);
  if (dynamic_cast<NativeNodeFactory *>(&f)) {
    rb_raise(rb_eNotImpError, "%s#create_node_instance is not implemented", rb_obj_classname(self));
  }
  const auto & o = NO::ref(options);
  return NIW::wrap(guard([&] {return f.create_node_instance(o);}));
}

// NodeInstanceWrapper

VALUE niw_initialize(int argc, VALUE * argv, VALUE self)
{
  VALUE node;
  rb_scan_args(argc, argv, "01", &node);
  if (NIL_P(node)) {
    NIW::ptr(self) = std::make_shared<rc::NodeInstanceWrapper>();
    return self;
  }
  if (!RTEST(rb_obj_is_kind_of(node, mNodeMethods))) {
    rb_raise(rb_eTypeError, "expected an RbROS2::Node or Lifecycle::LifecycleNode");
  }
  auto base = node_base_interface(node);
  auto cpp = with_node(node, [](const auto & n) {return std::shared_ptr<void>(n);});
  auto holder = std::make_shared<RubyNode>(make_callback(node), cpp, base);
  NIW::ptr(self) = guard([&] {
      return std::make_shared<rc::NodeInstanceWrapper>(
        holder, [](const std::shared_ptr<void> & p) {return static_cast<RubyNode *>(p.get())->base;});
    });
  return self;
}

VALUE niw_node_instance(VALUE self)
{
  auto instance = NIW::ref(self).get_node_instance();
  if (!instance) {return Qnil;}
  {
    std::lock_guard<std::mutex> lock(ruby_nodes_mutex);
    if (ruby_nodes.count(instance.get())) {
      return static_cast<RubyNode *>(instance.get())->object->proc();
    }
  }
  return Wrap<NodeInstance>::wrap(std::make_shared<NodeInstance>(NodeInstance{instance}));
}

VALUE niw_node_base_interface(VALUE self)
{
  auto & w = NIW::ref(self);
  auto instance = w.get_node_instance();
  auto base = guard([&] {return w.get_node_base_interface();});
  if (!base) {return Qnil;}
  // The interface object keeps the node instance alive.
  auto owner = std::make_shared<std::pair<std::shared_ptr<void>, ni::NodeBaseInterface::SharedPtr>>(
    instance, base);
  return Base::wrap(std::shared_ptr<ni::NodeBaseInterface>(owner, base.get()));
}

}  // namespace

void init_components()
{
  VALUE m = rb_define_module_under(mRbROS2, "Components");
  rb_set_end_proc([](VALUE) {exiting = true;}, Qnil);

  VALUE instance = Wrap<NodeInstance>::define("NodeInstance", m);
  rb_undef_alloc_func(instance);

  VALUE niw = NIW::define("NodeInstanceWrapper", m);
  rb_define_method(niw, "initialize", RUBY_METHOD_FUNC(niw_initialize), -1);
  rb_define_private_method(niw, "native_node_instance", RUBY_METHOD_FUNC(niw_node_instance), 0);
  rb_define_private_method(niw, "native_node_base_interface",
                           RUBY_METHOD_FUNC(niw_node_base_interface), 0);

  VALUE nf = NF::define("NodeFactory", m);
  rb_define_private_method(nf, "native_initialize", RUBY_METHOD_FUNC(nf_initialize), 1);
  rb_define_private_method(nf, "native_create_node_instance",
                           RUBY_METHOD_FUNC(nf_create_node_instance), 1);

  VALUE cm = rb_define_class_under(m, "ComponentManager", N::klass);
  rb_define_alloc_func(cm, manager_alloc);
  rb_define_private_method(cm, "native_initialize_manager", RUBY_METHOD_FUNC(cm_initialize), 5);
  rb_define_private_method(cm, "native_set_executor", RUBY_METHOD_FUNC(cm_set_executor), 1);
  rb_define_private_method(cm, "native_base_get_component_resources",
                           RUBY_METHOD_FUNC(cm_base_get_component_resources), 2);
  rb_define_private_method(cm, "native_base_create_component_factory",
                           RUBY_METHOD_FUNC(cm_base_create_component_factory), 1);
  rb_define_private_method(cm, "native_base_create_node_options",
                           RUBY_METHOD_FUNC(cm_base_create_node_options), 1);
  rb_define_private_method(cm, "native_base_add_node_to_executor",
                           RUBY_METHOD_FUNC(cm_base_add_node_to_executor), 1);
  rb_define_private_method(cm, "native_base_remove_node_from_executor",
                           RUBY_METHOD_FUNC(cm_base_remove_node_from_executor), 1);
  rb_define_private_method(cm, "native_base_on_load_node", RUBY_METHOD_FUNC(cm_base_on_load_node), 3);
  rb_define_private_method(cm, "native_base_on_unload_node",
                           RUBY_METHOD_FUNC(cm_base_on_unload_node), 3);
  rb_define_private_method(cm, "native_base_on_list_nodes",
                           RUBY_METHOD_FUNC(cm_base_on_list_nodes), 3);
  rb_define_private_method(cm, "native_node_wrappers", RUBY_METHOD_FUNC(cm_node_wrappers), 0);
}

}  // namespace rbros2
