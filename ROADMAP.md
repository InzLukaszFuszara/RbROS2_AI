# ROADMAP — RbROS2 (bindingi Ruby do `rclcpp`, ROS 2 Jazzy)

Legenda statusu: `✅` zrobione, `⬜` zaplanowane, `n/d` nie dotyczy Ruby
(uzasadnienie w kolumnie Ruby). Wersja 1.0 = 100% wierszy `✅` lub `n/d`
w sekcjach 0.x; wersje 1.x — w swoich sekcjach (pakiety towarzyszące).
Zasady nazewnictwa: `KNOWLEDGE.md`.

## Milestones

| Wersja | Milestone | Zakres | Pokrycie (narastająco) |
| --- | --- | --- | --- |
| 0.1.0 | **Core** ✅ | init/shutdown, Context, InitOptions, NodeOptions, Node (podstawy), Logger i logowanie, Duration, Time, Clock | ~15% |
| 0.2.0 | **Topics** ✅ | wiadomości (dynamiczny typesupport introspection), Publisher, Subscription, QoS, spin, Timer, Rate | ~35% |
| 0.3.0 | **Services** ✅ | Service, Client, Future, `spin_until_future_complete` | ~45% |
| 0.4.0 | **Parameters** ✅ | Parameter, ParameterValue, parametry węzła, callbacki, klienci parametrów, ParameterEventHandler | ~60% |
| 0.5.0 | **Executors & Graph** ✅ | Executory, CallbackGroup, API grafu ROS | ~72% |
| 0.6.0 | **Low level** ✅ | WaitSet, GuardCondition, zdarzenia QoS, MessageInfo, LoanedMessage, serializacja, Generic* | ~85% |
| 0.7.0 | **Time & introspection** ✅ | TimeSource, jump callbacks, statystyki topiców, content filter, network flow, introspekcja serwisów | ~93% |
| 0.8.0 | **Completeness** ✅ | interfejsy węzła (`node_interfaces`), warianty makr logowania, wyjątki, `QosOverridingOptions`, odroczona odpowiedź serwisu, wiele kontekstów | ~98% |
| 0.9.0 | **API freeze** ✅ | zamrożenie API (nazwy zgodne z konwencjami Ruby), pełne rdoc, `examples/`, testy integracyjne między procesami, benchmark | 100% (beta) |
| 1.0.0 | **Stable** | 100% API `rclcpp`, stabilne API gemu | 100% |
| 1.1.0 | **Actions** ✅ | `rclcpp_action`: serwer i klient akcji, uchwyty celów, typy akcji ładowane w czasie działania | 100% `rclcpp` + `rclcpp_action` |
| 1.2.0 | **Lifecycle** ✅ | `rclcpp_lifecycle`: `LifecycleNode`, stany i przejścia, `LifecyclePublisher`, encje zarządzane | + `rclcpp_lifecycle` |
| 1.3.0 | **Components** ✅ | `rclcpp_components`: `ComponentManager`, `ComponentManagerIsolated`, `NodeFactory`, komponenty C++ i Ruby | + `rclcpp_components` |

## Tabela funkcji: `rclcpp` → gem Ruby

### 0.1.0 — Core

| rclcpp (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `rclcpp::init(argc, argv, init_options, signal_handler_options)` | `RbROS2.init(argv = [], init_options: nil, signal_handler_options: :all)` | ✅ |
| `rclcpp::init_and_remove_ros_arguments(argc, argv, init_options)` | `RbROS2.init_and_remove_ros_arguments(argv, init_options: nil)` | ✅ |
| `rclcpp::remove_ros_arguments(argc, argv)` | `RbROS2.remove_ros_arguments(argv)` | ✅ |
| `rclcpp::shutdown(context, reason)` | `RbROS2.shutdown(context = nil, reason = ...)` | ✅ |
| `rclcpp::ok(context)` | `RbROS2.ok?(context = nil)` | ✅ |
| `rclcpp::on_shutdown(callback, context)` | `RbROS2.on_shutdown(context = nil) { }` | ✅ |
| `rclcpp::sleep_for(nanoseconds, context)` | `RbROS2.sleep_for(duration, context = nil)` | ✅ |
| `rclcpp::install_signal_handlers(options)` | `RbROS2.install_signal_handlers(options = :all)` | ✅ |
| `rclcpp::uninstall_signal_handlers()` | `RbROS2.uninstall_signal_handlers` | ✅ |
| `rclcpp::signal_handlers_installed()` | `RbROS2.signal_handlers_installed?` | ✅ |
| `rclcpp::get_current_signal_handler_options()` | `RbROS2.current_signal_handler_options` | ✅ |
| `rclcpp::SignalHandlerOptions` | symbole `:all`, `:sigint`, `:sigterm`, `:none` | ✅ |
| `rclcpp::add_will_overflow` / `add_will_underflow` / `sub_will_overflow` / `sub_will_underflow` | n/d — `Integer` w Ruby nie przepełnia się | n/d |
| `rclcpp::get_c_string` / `get_c_vector_string` | n/d — konwersja `String` wykonywana wewnętrznie | n/d |
| `rclcpp::to_string(T)` | n/d — `#to_s` | n/d |
| `rclcpp::contexts::get_global_default_context()` | `RbROS2::Context.global_default` | ✅ |
| `Context::Context()` | `RbROS2::Context.new` | ✅ |
| `Context::init(argc, argv, init_options)` | `Context#init(argv = [], init_options = nil)` | ✅ |
| `Context::is_valid()` | `Context#valid?` | ✅ |
| `Context::get_init_options()` | `Context#init_options` | ✅ |
| `Context::get_domain_id()` | `Context#domain_id` | ✅ |
| `Context::shutdown_reason()` | `Context#shutdown_reason` | ✅ |
| `Context::shutdown(reason)` | `Context#shutdown(reason)` | ✅ |
| `Context::sleep_for(nanoseconds)` | `Context#sleep_for(duration)` | ✅ |
| `Context::interrupt_all_sleep_for()` | `Context#interrupt_all_sleep_for` | ✅ |
| `Context::on_shutdown(callback)` | `Context#on_shutdown { }` | ✅ |
| `Context::add_on_shutdown_callback` / `remove_on_shutdown_callback` | `Context#add_on_shutdown_callback { }` → `OnShutdownCallbackHandle` / `#remove_on_shutdown_callback(handle)` | ✅ |
| `Context::add_pre_shutdown_callback` / `remove_pre_shutdown_callback` | `Context#add_pre_shutdown_callback { }` → `PreShutdownCallbackHandle` / `#remove_pre_shutdown_callback(handle)` | ✅ |
| `Context::get_on_shutdown_callbacks` / `get_pre_shutdown_callbacks` | `Context#on_shutdown_callbacks` / `#pre_shutdown_callbacks` (procedury Ruby) | ✅ |
| `Context::get_rcl_context()` / `get_sub_context<T>()` | n/d — wskaźniki rcl/C++ niedostępne w Ruby | n/d |
| `InitOptions::InitOptions()` | `RbROS2::InitOptions.new` | ✅ |
| `InitOptions::auto_initialize_logging()` / `(bool)` | `InitOptions#auto_initialize_logging?` / `#auto_initialize_logging=` | ✅ |
| `InitOptions::shutdown_on_signal` | `InitOptions#shutdown_on_signal?` / `#shutdown_on_signal=` | ✅ |
| `InitOptions::set_domain_id(id)` / `get_domain_id()` | `InitOptions#domain_id=` / `#domain_id` | ✅ |
| `InitOptions::use_default_domain_id()` | `InitOptions#use_default_domain_id` | ✅ |
| `InitOptions::get_rcl_init_options()` | n/d — struktura rcl | n/d |
| `NodeOptions::NodeOptions()` | `RbROS2::NodeOptions.new` | ✅ |
| `NodeOptions::context()` / `(ctx)` | `NodeOptions#context` / `#context=` | ✅ |
| `NodeOptions::arguments()` / `(args)` | `NodeOptions#arguments` / `#arguments=` | ✅ |
| `NodeOptions::use_global_arguments()` / `(bool)` | `NodeOptions#use_global_arguments?` / `=` | ✅ |
| `NodeOptions::enable_rosout()` / `(bool)` | `NodeOptions#enable_rosout?` / `=` | ✅ |
| `NodeOptions::use_intra_process_comms()` / `(bool)` | `NodeOptions#use_intra_process_comms?` / `=` | ✅ |
| `NodeOptions::enable_topic_statistics()` / `(bool)` | `NodeOptions#enable_topic_statistics?` / `=` | ✅ |
| `NodeOptions::start_parameter_services()` / `(bool)` | `NodeOptions#start_parameter_services?` / `=` | ✅ |
| `NodeOptions::start_parameter_event_publisher()` / `(bool)` | `NodeOptions#start_parameter_event_publisher?` / `=` | ✅ |
| `NodeOptions::use_clock_thread()` / `(bool)` | `NodeOptions#use_clock_thread?` / `=` | ✅ |
| `NodeOptions::enable_logger_service()` / `(bool)` | `NodeOptions#enable_logger_service?` / `=` | ✅ |
| `NodeOptions::allow_undeclared_parameters()` / `(bool)` | `NodeOptions#allow_undeclared_parameters?` / `=` | ✅ |
| `NodeOptions::automatically_declare_parameters_from_overrides()` / `(bool)` | `NodeOptions#automatically_declare_parameters_from_overrides?` / `=` | ✅ |
| `NodeOptions::clock_type()` / `(type)` | `NodeOptions#clock_type` / `=` | ✅ |
| `NodeOptions::allocator()` / `get_rcl_node_options()` | n/d — alokator/struktura C++ | n/d |
| `Node::Node(name, namespace, options)` | `RbROS2::Node.new(name, namespace = '', options: nil)` | ✅ |
| `Node::get_name()` | `Node#name` | ✅ |
| `Node::get_namespace()` | `Node#namespace` | ✅ |
| `Node::get_fully_qualified_name()` | `Node#fully_qualified_name` | ✅ |
| `Node::get_logger()` | `Node#logger` | ✅ |
| `Node::get_clock()` | `Node#clock` | ✅ |
| `Node::now()` | `Node#now` | ✅ |
| `Node::get_node_options()` | `Node#node_options` | ✅ |
| `Node::get_sub_namespace()` | `Node#sub_namespace` | ✅ |
| `Node::get_effective_namespace()` | `Node#effective_namespace` | ✅ |
| `Node::create_sub_node(sub_namespace)` | `Node#create_sub_node(sub_namespace)` | ✅ |
| `rclcpp::get_logger(name)` | `RbROS2.get_logger(name)` | ✅ |
| `rclcpp::get_node_logger(rcl_node)` | n/d — użyj `Node#logger` (wskaźnik rcl) | n/d |
| `rclcpp::get_logging_directory()` | `RbROS2.logging_directory` | ✅ |
| `Logger::get_name()` | `Logger#name` | ✅ |
| `Logger::get_child(suffix)` | `Logger#get_child(suffix)` | ✅ |
| `Logger::set_level(level)` | `Logger#level=` (`:unset`, `:debug`, `:info`, `:warn`, `:error`, `:fatal`) | ✅ |
| `Logger::get_effective_level()` | `Logger#effective_level` | ✅ |
| `RCLCPP_DEBUG/INFO/WARN/ERROR/FATAL(logger, ...)` | `Logger#debug/info/warn/error/fatal(message)` | ✅ |
| `Duration::Duration(seconds, nanoseconds)` | `RbROS2::Duration.new(seconds, nanoseconds = 0)` | ✅ |
| `Duration::from_seconds(s)` / `from_nanoseconds(ns)` | `Duration.from_seconds(s)` / `.from_nanoseconds(ns)` | ✅ |
| `Duration::nanoseconds()` / `seconds()` | `Duration#nanoseconds` / `#seconds` | ✅ |
| `Duration::max()` | `Duration.max` | ✅ |
| `Duration::operator+ - * == != < <= > >=` | `Duration#+ - *`, `Comparable` (`<=>`) | ✅ |
| `Duration::to_chrono<T>()` / `to_rmw_time()` | n/d — typy C++ | n/d |
| `Time::Time(seconds, nanoseconds, clock_type)` | `RbROS2::Time.new(seconds = 0, nanoseconds = 0, clock_type = :system_time)` | ✅ |
| `Time::nanoseconds()` / `seconds()` | `Time#nanoseconds` / `#seconds` | ✅ |
| `Time::get_clock_type()` | `Time#clock_type` | ✅ |
| `Time::max(clock_type)` | `Time.max(clock_type = :system_time)` | ✅ |
| `Time::operator+ -` / porównania | `Time#+`, `Time#-`, `Comparable` | ✅ |
| `Clock::Clock(clock_type)` | `RbROS2::Clock.new(clock_type = :system_time)` | ✅ |
| `Clock::now()` | `Clock#now` | ✅ |
| `Clock::get_clock_type()` | `Clock#clock_type` | ✅ |
| `Clock::ros_time_is_active()` | `Clock#ros_time_is_active?` | ✅ |
| `Clock::sleep_until(until, context)` | `Clock#sleep_until(time, context = nil)` | ✅ |
| `Clock::sleep_for(rel_time, context)` | `Clock#sleep_for(duration, context = nil)` | ✅ |
| `Clock::started()` | `Clock#started?` | ✅ |
| `Clock::wait_until_started(context)` / `(timeout, context, wait_tick_ns)` | `Clock#wait_until_started(timeout = nil, context = nil)` | ✅ |
| `Clock::cancel_sleep_or_wait()` | `Clock#cancel_sleep_or_wait` | ✅ |
| `Clock::create_jump_callback(pre, post, threshold)` | `Clock#create_jump_callback(threshold, pre:, post:)` | ✅ (0.7) |
| `Clock::get_clock_handle()` / `get_clock_mutex()` | n/d — wskaźnik rcl / mutex C++ | n/d |

### 0.2.0 — Topics

| rclcpp (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `rclcpp::get_typesupport_library(type, typesupport_identifier)` | wewnętrznie w `RbROS2::MessageType.new(type)` | ✅ |
| `rclcpp::get_message_typesupport_handle(type, typesupport_identifier, library)` | wewnętrznie w `RbROS2::MessageType.new(type)` | ✅ |
| `rclcpp::get_typesupport_handle` (przestarzałe w Jazzy) | n/d — użyj `get_message_typesupport_handle` | n/d |
| Typy wiadomości (struktury generowane przez `rosidl`) | `RbROS2::Message.load('std_msgs/msg/String')` → klasa z polami, `#to_h`, `#serialize`, `.deserialize` | ✅ |
| `Node::create_publisher<MsgT>(topic, qos, options)` | `Node#create_publisher(msg_type, topic, qos, options: nil)` | ✅ |
| `Node::create_subscription<MsgT>(topic, qos, callback, options)` | `Node#create_subscription(msg_type, topic, qos, options: nil) { \|msg\| }` | ✅ |
| `Node::create_wall_timer(period, callback, group, autostart)` | `Node#create_wall_timer(period, autostart: true) { }` (`group:`) | ✅ |
| `Node::create_timer(period, callback, group)` | `Node#create_timer(period) { }` (`group:`) | ✅ |
| `rclcpp::create_timer(node, clock, period, callback, group, autostart)` | `RbROS2.create_timer(node, clock, period, autostart: true, group: nil) { }` | ✅ |
| `Publisher::publish(msg)` | `Publisher#publish(msg)` | ✅ |
| `Publisher::get_topic_name()` | `Publisher#topic_name` | ✅ |
| `Publisher::get_subscription_count()` | `Publisher#subscription_count` | ✅ |
| `Publisher::get_intra_process_subscription_count()` | `Publisher#intra_process_subscription_count` | ✅ |
| `Publisher::get_actual_qos()` | `Publisher#actual_qos` | ✅ |
| `Publisher::assert_liveliness()` | `Publisher#assert_liveliness` | ✅ |
| `Publisher::get_gid()` | `Publisher#gid` (Array bajtów) | ✅ |
| `Publisher::get_queue_size()` | `Publisher#queue_size` | ✅ |
| `Publisher::is_durability_transient_local()` | `Publisher#durability_transient_local?` | ✅ |
| `Publisher::wait_for_all_acked(timeout)` | `Publisher#wait_for_all_acked(timeout = nil)` | ✅ |
| `Publisher::get_publisher_handle()` | n/d — wskaźnik rcl | n/d |
| `PublisherOptions::use_default_callbacks` / `use_intra_process_comm` | `PublisherOptions#use_default_callbacks?` / `=`, `#use_intra_process_comm` / `=` | ✅ |
| `SubscriptionOptions::use_default_callbacks` / `use_intra_process_comm` / `ignore_local_publications` | `SubscriptionOptions#…?` / `=` (te same nazwy) | ✅ |
| `*Options::callback_group` | `#callback_group` / `=` | ✅ |
| `*Options::event_callbacks` | `#event_callbacks` / `=` | ✅ (0.6) |
| `*Options::require_unique_network_flow_endpoints` | `#require_unique_network_flow_endpoints` / `=` | ✅ (0.7) |
| `SubscriptionOptions::topic_stats_options` / `content_filter_options` | `#topic_stats_options` / `#content_filter_options` | ✅ (0.7) |
| `*Options::qos_overriding_options` | `#qos_overriding_options` / `=` | ✅ (0.8) |
| `*Options::intra_process_buffer_type` / `rmw_implementation_payload` / `allocator` | n/d — szczegóły C++/alokatory | n/d |
| `Subscription::get_topic_name()` | `Subscription#topic_name` | ✅ |
| `Subscription::get_actual_qos()` | `Subscription#actual_qos` | ✅ |
| `Subscription::get_publisher_count()` | `Subscription#publisher_count` | ✅ |
| `Subscription::take(msg, info)` | `Subscription#take` → `[msg, message_info]` lub `nil` | ✅ (0.6) |
| `Subscription::is_serialized()` | `Subscription#serialized?` | ✅ (0.6) |
| `Subscription::get_subscription_handle()` | n/d — wskaźnik rcl | n/d |
| `QoS::QoS(depth)` / `QoS(QoSInitialization)` | `RbROS2::QoS.new(depth)` / `QoS.new(RbROS2::KeepLast.new(n))` / `QoS.new(RbROS2::KeepAll.new)` | ✅ |
| `KeepLast(depth)` / `KeepAll()` | `RbROS2::KeepLast.new(depth)` / `RbROS2::KeepAll.new` | ✅ |
| `QoS::keep_last/keep_all/reliable/best_effort/reliability_best_available/durability_volatile/transient_local/durability_best_available` | identyczne nazwy metod (zwracają `self`) | ✅ |
| `QoS::history/reliability/durability/liveliness(...)` | `QoS#history(policy = nil)` itd. — bez argumentu getter, z argumentem setter | ✅ |
| `QoS::deadline/lifespan/liveliness_lease_duration/avoid_ros_namespace_conventions` | identyczne nazwy metod (getter/setter) | ✅ |
| `QoS::depth()` / `operator==` | `QoS#depth` / `QoS#==` | ✅ |
| `QoS::get_rmw_qos_profile()` / `QoSInitialization::from_rmw()` / przeciążenia z typami `rmw_*` | n/d — struktury rmw | n/d |
| `SensorDataQoS`, `ParametersQoS`, `ServicesQoS`, `ParameterEventsQoS`, `RosoutQoS`, `SystemDefaultsQoS`, `ClockQoS`, `BestAvailableQoS` | klasy o tych samych nazwach (opcjonalny argument historii) | ✅ |
| `rclcpp::qos_check_compatible(pub, sub)` | `RbROS2.qos_check_compatible(pub_qos, sub_qos)` → `QoSCheckCompatibleResult` | ✅ |
| `rclcpp::spin(node)` | `RbROS2.spin(node)` | ✅ |
| `rclcpp::spin_some(node)` | `RbROS2.spin_some(node)` | ✅ |
| `rclcpp::spin_all(node, max_duration)` | `RbROS2.spin_all(node, max_duration)` | ✅ |
| `rclcpp::spin_until_future_complete(node, future, timeout)` | `RbROS2.spin_until_future_complete(node, future, timeout = nil)` | ✅ (0.3) |
| `rclcpp::FutureReturnCode` | `:success`, `:interrupted`, `:timeout` | ✅ (0.3) |
| `TimerBase::cancel()` / `reset()` | `Timer#cancel` / `#reset` | ✅ |
| `TimerBase::is_canceled()` / `is_ready()` / `is_steady()` | `Timer#canceled?` / `#ready?` / `#steady?` | ✅ |
| `TimerBase::time_until_trigger()` | `Timer#time_until_trigger` | ✅ |
| `TimerBase::get_clock()` | `Timer#clock` | ✅ |
| `TimerBase::set_on_reset_callback()` / `clear_on_reset_callback()` | `Timer#on_reset { \|count\| }` / `#clear_on_reset_callback` | ✅ |
| `TimerBase::call()` / `execute_callback(data)` | `Timer#call` / `#execute_callback` | ✅ (0.6) |
| `TimerBase::get_timer_handle()` / `exchange_in_use_by_wait_set_state()` | n/d — wskaźnik rcl / stan wewnętrzny | n/d |
| `Rate::Rate(rate, clock)` / `Rate(period, clock)` / `WallRate(rate)` | `RbROS2::Rate.new(rate_or_period, clock = nil)` / `WallRate.new(rate_or_period)` | ✅ |
| `Rate::sleep()` / `reset()` / `period()` / `get_type()` | `Rate#sleep` / `#reset` / `#period` / `#type` | ✅ |
| `Rate::is_steady()` (przestarzałe w Jazzy) | n/d — użyj `Rate#type` | n/d |
| `GenericRate<Clock>` (przestarzałe) | n/d — użyj `Rate` / `WallRate` | n/d |
| `rclcpp::expand_topic_or_service_name(name, node, ns, is_service)` | `RbROS2.expand_topic_or_service_name(name, node_name, ns, service: false)` | ✅ |
| `NodeOptions::clock_qos()` / `parameter_event_qos()` / `rosout_qos()` (z 0.1) | `NodeOptions#clock_qos` / `#parameter_event_qos` / `#rosout_qos` (+ `=`) | ✅ |
| `Duration(builtin_interfaces::msg::Duration)` / `operator builtin_interfaces::msg::Duration` (z 0.1) | `Duration.from_msg(msg)` / `Duration#to_msg` | ✅ |
| `Time(builtin_interfaces::msg::Time, clock_type)` / `operator builtin_interfaces::msg::Time` (z 0.1) | `Time.from_msg(msg, clock_type = :ros_time)` / `Time#to_msg` | ✅ |

### 0.3.0 — Services

| rclcpp (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `rclcpp::get_service_typesupport_handle(type, typesupport_identifier, library)` | wewnętrznie w `RbROS2::ServiceType.new` | ✅ |
| Typy serwisów (`rosidl`, `ServiceT::Request` / `ServiceT::Response`) | `RbROS2::ServiceDefinition.load('pkg/srv/Name')` → klasa z `::Request` i `::Response` | ✅ |
| `Node::create_service<SrvT>(name, callback, qos, group)` | `Node#create_service(srv_type, name, qos: ServicesQoS.new) { \|req, res\| }` (`group:`) | ✅ |
| callback `(request, response)` / `(request_header, request, response)` | blok z 2 lub 3 argumentami | ✅ |
| callback z odroczoną odpowiedzią `(request_header, request)` / `(service, request_header, request)` | `Node#create_service(..., defer_response: true) { \|id, req\| }` lub `{ \|service, id, req\| }` + `Service#send_response` | ✅ (0.8) |
| `Node::create_client<SrvT>(name, qos, group)` | `Node#create_client(srv_type, name, qos: ServicesQoS.new)` (`group:`) | ✅ |
| `Node::create_generic_client(name, type, qos, group)` / `GenericClient` | `Node#create_generic_client` | ✅ (0.6) |
| `ServiceBase::get_service_name()` | `Service#service_name` | ✅ |
| `Service::take_request(request, header)` | `Service#take_request` → `[request, request_id]` lub `nil` | ✅ |
| `Service::send_response(header, response)` | `Service#send_response(request_id, response)` | ✅ |
| `ServiceBase::get_request_subscription_actual_qos()` / `get_response_publisher_actual_qos()` | `Service#request_subscription_actual_qos` / `#response_publisher_actual_qos` | ✅ |
| `ServiceBase::set_on_new_request_callback()` / `clear_on_new_request_callback()` | `Service#on_new_request { }` / `#clear_on_new_request_callback` | ✅ (0.6) |
| `ClientBase::wait_for_service(timeout)` | `Client#wait_for_service(timeout = nil)` | ✅ |
| `ClientBase::service_is_ready()` | `Client#service_is_ready?` | ✅ |
| `ClientBase::get_service_name()` | `Client#service_name` | ✅ |
| `Client::async_send_request(request)` | `Client#async_send_request(request)` → `Future` | ✅ |
| `Client::async_send_request(request, callback)` | `Client#async_send_request(request) { \|future\| }` | ✅ |
| `Client::remove_pending_request(id)` | `Client#remove_pending_request(id)` | ✅ |
| `Client::prune_pending_requests()` | `Client#prune_pending_requests` | ✅ |
| `Client::prune_requests_older_than(time, pruned)` | `Client#prune_requests_older_than(time, pruned_requests = nil)` | ✅ |
| `Client::take_response(response, header)` | `Client#take_response` → `[response, request_id]` lub `nil` | ✅ |
| `ClientBase::get_request_publisher_actual_qos()` / `get_response_subscription_actual_qos()` | `Client#request_publisher_actual_qos` / `#response_subscription_actual_qos` | ✅ |
| `ClientBase::set_on_new_response_callback()` / `clear_on_new_response_callback()` | `Client#on_new_response { }` / `#clear_on_new_response_callback` | ✅ (0.6) |
| `FutureAndRequestId` (`get`, `wait`, `wait_for`, `wait_until`, `valid`, `request_id`) | `RbROS2::Future#get` / `#wait` / `#wait_for` / `#wait_until` / `#valid?` / `#request_id` | ✅ |
| `Client::async_send_request` z `SharedFuture` / `SharedFutureWithRequest` (wariant callbacku z żądaniem) | `Client#async_send_request(request) { \|future\| }` | n/d — żądanie dostępne w domknięciu bloku |
| `rmw_request_id_t` | `RbROS2::RequestId` (`writer_guid`, `sequence_number`) | ✅ |
| `rclcpp::spin_until_future_complete(node, future, timeout)` | `RbROS2.spin_until_future_complete(node, future, timeout = nil)` | ✅ |
| `rclcpp::FutureReturnCode` | `:success`, `:interrupted`, `:timeout` | ✅ |
| `Service::get_service_handle()` / `Client::get_client_handle()` / `get_rcl_node_handle()` | n/d — wskaźniki rcl | n/d |
| `ServiceBase/ClientBase::exchange_in_use_by_wait_set_state()` | n/d — stan wewnętrzny executora | n/d |

### 0.4.0 — Parameters

| rclcpp (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `Node::declare_parameter(name, default_value, descriptor, ignore_override)` | `Node#declare_parameter(name, default_value = nil, descriptor: nil, ignore_override: false)` → wartość | ✅ |
| `Node::declare_parameter(name, ParameterType, descriptor, ignore_override)` | `Node#declare_parameter(name, :integer, ...)` (symbol typu) | ✅ |
| `Node::declare_parameter<T>(...)` (szablony) | j.w. — typ wynika z wartości Ruby | ✅ |
| `Node::declare_parameters(namespace, map)` / `(namespace, map<name, pair<value, descriptor>>)` | `Node#declare_parameters(namespace, { name => value \| [value, descriptor] }, ignore_overrides: false)` | ✅ |
| `Node::undeclare_parameter(name)` | `Node#undeclare_parameter(name)` | ✅ |
| `Node::has_parameter(name)` | `Node#parameter?(name)` | ✅ |
| `Node::set_parameter(p)` / `set_parameters(v)` / `set_parameters_atomically(v)` | `Node#set_parameter(p)` / `#set_parameters(list)` / `#set_parameters_atomically(list)` → `SetParametersResult` | ✅ |
| `Node::get_parameter(name)` / `get_parameter(name, out)` | `Node#get_parameter(name)` → `Parameter` (wyjątek, gdy brak) | ✅ |
| `Node::get_parameter_or(name, alternative)` / `(name, out, alternative)` | `Node#get_parameter_or(name, alternative)` → wartość | ✅ |
| `Node::get_parameters(names)` | `Node#get_parameters(names)` → `Array<Parameter>` | ✅ |
| `Node::get_parameters(prefix, map)` | `Node#get_parameters(prefix)` → `Hash` lub `nil` | ✅ |
| `Node::describe_parameter(name)` / `describe_parameters(names)` | `Node#describe_parameter(name)` / `#describe_parameters(names)` → `ParameterDescriptor` | ✅ |
| `Node::get_parameter_types(names)` | `Node#get_parameter_types(names)` → symbole | ✅ |
| `Node::list_parameters(prefixes, depth)` | `Node#list_parameters(prefixes, depth)` → `ListParametersResult` | ✅ |
| `Node::add_pre_set_parameters_callback` / `remove_pre_set_parameters_callback` | `Node#add_pre_set_parameters_callback { \|params\| }` (modyfikacja tablicy) / `#remove_pre_set_parameters_callback(handle)` | ✅ |
| `Node::add_on_set_parameters_callback` / `remove_on_set_parameters_callback` | `Node#add_on_set_parameters_callback { \|params\| result }` / `#remove_on_set_parameters_callback(handle)` | ✅ |
| `Node::add_post_set_parameters_callback` / `remove_post_set_parameters_callback` | `Node#add_post_set_parameters_callback { \|params\| }` / `#remove_post_set_parameters_callback(handle)` | ✅ |
| `PreSetParametersCallbackHandle` / `OnSetParametersCallbackHandle` / `PostSetParametersCallbackHandle` | klasy o tych nazwach | ✅ |
| `NodeOptions::parameter_overrides()` / `(v)` / `append_parameter_override(name, value)` | `NodeOptions#parameter_overrides` / `=` / `#append_parameter_override(name, value)` | ✅ |
| `NodeOptions::parameter_event_publisher_options()` / `(o)` | `NodeOptions#parameter_event_publisher_options` / `=` | ✅ |
| `Parameter::Parameter(name)` / `(name, value)` / `(name, ParameterValue)` | `RbROS2::Parameter.new(name, value = nil)` | ✅ |
| `Parameter::get_name/get_type/get_type_name/get_parameter_value` | `Parameter#name/#type/#type_name/#parameter_value` | ✅ |
| `Parameter::get_value<T>()` | `Parameter#value` | ✅ |
| `Parameter::as_bool/as_int/as_double/as_string/as_byte_array/as_bool_array/as_integer_array/as_double_array/as_string_array` | identyczne nazwy metod | ✅ |
| `Parameter::value_to_string()` / `operator<<` | `Parameter#value_to_string` / `#to_s` | ✅ |
| `Parameter::to_parameter_msg()` / `from_parameter_msg()` / `get_value_message()` | `Parameter#to_parameter_msg` / `.from_parameter_msg` / `#value_message` | ✅ |
| `Parameter::operator==` / `operator!=` | `Parameter#==` | ✅ |
| `ParameterValue::ParameterValue(...)` (przeciążenia typów) | `RbROS2::ParameterValue.new(value = nil, type = nil)` | ✅ |
| `ParameterValue(rcl_interfaces::msg::ParameterValue)` / `to_value_msg()` | `ParameterValue.from_value_msg(msg)` / `#to_value_msg` | ✅ |
| `ParameterValue::get_type()` / `get<T>()` / `operator==` | `ParameterValue#type` / `#get` / `#==` | ✅ |
| `rclcpp::ParameterType`, `to_string(ParameterType)` | symbole `:not_set`, `:bool`, `:integer`, … / n/d (`Symbol#to_s`) | ✅ |
| `rclcpp::to_string(ParameterValue)` / `to_string(Parameter)` / `to_string(vector<Parameter>)` | `ParameterValue#to_s` / `Parameter#to_s` / n/d (`Array#map(&:to_s)`) | ✅ |
| `ParameterTypeException` / pozostałe wyjątki parametrów | `RbROS2::ParameterTypeException`, `RbROS2::Exceptions::*` (0.8) | ✅ |
| `AsyncParametersClient(node, remote_node_name, qos, group)` | `RbROS2::AsyncParametersClient.new(node, remote_node_name = '', qos: ParametersQoS.new, group: nil)` | ✅ |
| `AsyncParametersClient::get_parameters/describe_parameters/get_parameter_types/set_parameters/set_parameters_atomically/list_parameters` (z callbackiem) | identyczne nazwy → `Future`, opcjonalny blok | ✅ |
| `AsyncParametersClient::delete_parameters` / `load_parameters(yaml)` / `load_parameters(parameter_map)` | `#delete_parameters(names)` / `#load_parameters(path_or_map)` | ✅ |
| `AsyncParametersClient::service_is_ready` / `wait_for_service` | `#service_is_ready?` / `#wait_for_service(timeout = nil)` | ✅ |
| `AsyncParametersClient::on_parameter_event(callback, qos)` / statyczne `on_parameter_event(node, callback, qos)` | `#on_parameter_event(qos:) { }` / `.on_parameter_event(node, qos:) { }` → `Subscription` | ✅ |
| `SyncParametersClient(node, remote_node_name, qos)` | `RbROS2::SyncParametersClient.new(node, remote_node_name = '', qos: ParametersQoS.new)` | ✅ |
| `SyncParametersClient::get_parameters/describe_parameters/get_parameter_types/set_parameters/set_parameters_atomically/delete_parameters/load_parameters/list_parameters` (timeout) | identyczne nazwy, ostatni argument `timeout = nil` | ✅ |
| `SyncParametersClient::has_parameter` / `get_parameter<T>(name)` / `get_parameter(name, default)` | `#parameter?` / `#get_parameter(name, default = brak)` | ✅ |
| `SyncParametersClient::service_is_ready` / `wait_for_service` / `on_parameter_event` | `#service_is_ready?` / `#wait_for_service` / `#on_parameter_event { }` | ✅ |
| `SyncParametersClient(executor, node, ...)` (własny executor) | `SyncParametersClient.new(..., executor:)` | ✅ |
| `ParameterEventHandler(node, qos)` | `RbROS2::ParameterEventHandler.new(node, qos: ParameterEventsQoS.new)` | ✅ |
| `ParameterEventHandler::add_parameter_callback` / `remove_parameter_callback` | `#add_parameter_callback(name, node_name = '') { \|param\| }` / `#remove_parameter_callback(handle)` | ✅ |
| `ParameterEventHandler::add_parameter_event_callback` / `remove_parameter_event_callback` | `#add_parameter_event_callback { \|event\| }` / `#remove_parameter_event_callback(handle)` | ✅ |
| `ParameterEventHandler::get_parameter_from_event` (oba warianty) / `get_parameters_from_event` | `.get_parameter_from_event(event, name, node_name = '')` / `.get_parameters_from_event(event)` | ✅ |
| `ParameterCallbackHandle` / `ParameterEventCallbackHandle` | klasy o tych nazwach (`#parameter_name`, `#node_name`) | ✅ |
| `ParameterEventsFilter(event, names, types)` / `get_events()` | `RbROS2::ParameterEventsFilter.new(event, names, types)` / `#events` | ✅ |
| `ParameterService(node_base, node_services, node_params, qos)` | `RbROS2::ParameterService.new(node, qos: ParametersQoS.new)` | ✅ |
| `rclcpp::parameter_map_from_yaml_file(path, node_fqn)` | `RbROS2.parameter_map_from_yaml_file(path, node_fqn = nil)` | ✅ |
| `rclcpp::parameters_from_map(map, node_fqn)` | `RbROS2.parameters_from_map(map, node_fqn = nil)` | ✅ |
| `rclcpp::parameter_map_from(rcl_params_t*)` / `parameter_value_from(rcl_variant_t*)` | n/d — struktury rcl | n/d |

### 0.5.0 — Executors & Graph

| rclcpp (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `executors::SingleThreadedExecutor(options)` | `RbROS2::Executors::SingleThreadedExecutor.new(options = nil)` | ✅ |
| `executors::MultiThreadedExecutor(options, number_of_threads, yield_before_execute, timeout)` | `RbROS2::Executors::MultiThreadedExecutor.new(options = nil, number_of_threads = 0, yield_before_execute: false, timeout: nil)` | ✅ |
| `executors::StaticSingleThreadedExecutor(options)` | `RbROS2::Executors::StaticSingleThreadedExecutor.new(options = nil)` | ✅ |
| `experimental::executors::EventsExecutor(events_queue, execute_timers_separate_thread, options)` | `RbROS2::Executors::EventsExecutor.new(options = nil, execute_timers_separate_thread: false)` (domyślna kolejka `SimpleEventsQueue`) | ✅ |
| `ExecutorOptions` (`context`, `max_conditions`) | `RbROS2::ExecutorOptions#context` / `=`, `#max_conditions` / `=` | ✅ |
| `ExecutorOptions::memory_strategy` | `#memory_strategy` / `=` | ✅ (0.6) |
| `Executor::add_node(node, notify)` / `remove_node(node, notify)` | `Executor#add_node(node, notify = true)` / `#remove_node(node, notify = true)` | ✅ |
| `Executor::add_callback_group(group, node_base, notify)` / `remove_callback_group(group, notify)` | `Executor#add_callback_group(group, node, notify = true)` / `#remove_callback_group(group, notify = true)` | ✅ |
| `Executor::get_all_callback_groups` / `get_manually_added_callback_groups` / `get_automatically_added_callback_groups_from_nodes` | `Executor#all_callback_groups` / `#manually_added_callback_groups` / `#automatically_added_callback_groups_from_nodes` | ✅ |
| `Executor::spin()` / `spin_some(max_duration)` / `spin_all(max_duration)` / `spin_once(timeout)` | `Executor#spin` / `#spin_some(max_duration = nil)` / `#spin_all(max_duration)` / `#spin_once(timeout = nil)` | ✅ |
| `Executor::spin_node_once(node, timeout)` / `spin_node_some(node)` / `spin_node_all(node, max_duration)` | `Executor#spin_node_once(node, timeout = nil)` / `#spin_node_some(node)` / `#spin_node_all(node, max_duration)` | ✅ |
| `Executor::spin_until_future_complete(future, timeout)` | `Executor#spin_until_future_complete(future, timeout = nil)` → `:success` / `:interrupted` / `:timeout` | ✅ |
| `Executor::cancel()` / `is_spinning()` | `Executor#cancel` / `#spinning?` | ✅ |
| `MultiThreadedExecutor::get_number_of_threads()` | `Executors::MultiThreadedExecutor#number_of_threads` | ✅ |
| `Node::create_callback_group(type, automatically_add_to_executor_with_node)` | `Node#create_callback_group(type, automatically_add_to_executor_with_node: true)` | ✅ |
| `Node::for_each_callback_group(fn)` | `Node#for_each_callback_group { \|group\| }` | ✅ |
| `CallbackGroup::type()` / `can_be_taken_from()` / `automatically_add_to_executor_with_node()` / `size()` | `CallbackGroup#type` / `#can_be_taken_from?` / `#automatically_add_to_executor_with_node?` / `#size` | ✅ |
| `CallbackGroupType` | `:mutually_exclusive`, `:reentrant` | ✅ |
| argument `group` fabryk (`create_wall_timer`, `create_timer`, `rclcpp::create_timer`, `create_service`, `create_client`, `AsyncParametersClient`) | słowo kluczowe `group:` | ✅ |
| `PublisherOptions::callback_group` / `SubscriptionOptions::callback_group` | `#callback_group` / `=` | ✅ |
| `SyncParametersClient(executor, node, remote_node_name, qos)` | `SyncParametersClient.new(node, remote_node_name, qos:, executor:)` | ✅ |
| `rclcpp::on_shutdown`, `Context` callbacki shutdown (z 0.1) | jak w tabeli 0.1 | ✅ |
| `Node::get_node_names()` | `Node#node_names` | ✅ |
| `Node::get_topic_names_and_types()` / `get_service_names_and_types()` | `Node#topic_names_and_types(no_demangle: false)` / `#service_names_and_types` → `Hash` | ✅ |
| `Node::get_service_names_and_types_by_node(name, ns)` | `Node#get_service_names_and_types_by_node(name, ns)` | ✅ |
| `NodeGraph::get_client_names_and_types_by_node` / `get_publisher_names_and_types_by_node` / `get_subscriber_names_and_types_by_node` | identyczne nazwy w `Node` | ✅ |
| `NodeGraph::get_node_names_and_namespaces()` / `get_node_names_with_enclaves()` | `Node#node_names_and_namespaces` / `#node_names_with_enclaves` | ✅ |
| `Node::count_publishers` / `count_subscribers` / `count_clients` / `count_services` | identyczne nazwy | ✅ |
| `Node::get_publishers_info_by_topic` / `get_subscriptions_info_by_topic` | identyczne nazwy (`no_mangle: false`) → `TopicEndpointInfo` | ✅ |
| `TopicEndpointInfo` (node_name, node_namespace, topic_type, endpoint_type, endpoint_gid, qos_profile, topic_type_hash) | atrybuty o tych nazwach (`topic_type_hash` jako `"RIHS01_…"`) | ✅ |
| `Node::get_graph_event()` / `wait_for_graph_change(event, timeout)` | `Node#graph_event` / `#wait_for_graph_change(event, timeout)` | ✅ |

### 0.6.0 — Low level

| rclcpp (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `WaitSet` / `ThreadSafeWaitSet` (konstruktor z listami encji i kontekstem) | `RbROS2::WaitSet.new(subscriptions: [], guard_conditions: [], timers: [], clients: [], services: [], waitables: [], context: nil)` / `ThreadSafeWaitSet.new(...)` | ✅ |
| `StaticWaitSet<N...>` | n/d — rozmiary są parametrami szablonu C++ (użyj `WaitSet`) | n/d |
| `WaitSet::add_/remove_subscription/guard_condition/timer/client/service/waitable` | identyczne nazwy (`add_subscription(sub)` …) | ✅ |
| `WaitSet::prune_deleted_entities()` / `wait(timeout)` | `#prune_deleted_entities` / `#wait(timeout = nil)` (+ wariant z blokiem) → `WaitResult` | ✅ |
| `WaitResult::kind()` / `get_wait_set()` | `WaitResult#kind` (`:ready`, `:timeout`, `:empty`, `:invalid`) / `#wait_set` | ✅ |
| `WaitResult::next_ready_subscription/service/client/waitable()` | identyczne nazwy → obiekt Ruby lub `nil` | ✅ |
| `WaitResult::peek_next_ready_timer(start)` / `clear_timer_with_index(index)` | `#peek_next_ready_timer(start_index = 0)` → `[timer, index]` / `#clear_timer_with_index(index)` | ✅ |
| `ExecutorOptions::memory_strategy`, `memory_strategies::create_default_strategy()` | `ExecutorOptions#memory_strategy` / `=`, `RbROS2::MemoryStrategies.create_default_strategy` → `MemoryStrategy` | ✅ |
| `GuardCondition(context)` / `trigger()` / `set_on_trigger_callback()` | `RbROS2::GuardCondition.new(context = nil)` / `#trigger` / `#on_trigger { \|count\| }` (bez bloku: wyczyszczenie) | ✅ |
| `GuardCondition::get_context()` | n/d — brak w Jazzy | n/d |
| `Event::check_and_clear()` / `set()` / `check()` | `Event#check_and_clear` / `#set` / `#check?` | ✅ (0.5) |
| `PublisherEventCallbacks` / `SubscriptionEventCallbacks` (deadline, liveliness, incompatible_qos, incompatible_type, matched, message_lost) | `PublisherOptions#event_callbacks` / `SubscriptionOptions#event_callbacks` (`Hash` klucz → `Proc`, status jako `Hash`) | ✅ |
| `PublisherBase::set_on_new_qos_event_callback` / `clear_on_new_qos_event_callback` | `Publisher#on_new_qos_event(type) { \|count\| }` / `#clear_on_new_qos_event_callback(type)` | ✅ |
| `SubscriptionBase::set_on_new_message_callback` / `clear_on_new_message_callback` | `Subscription#on_new_message { \|count\| }` / `#clear_on_new_message_callback` | ✅ |
| `SubscriptionBase::set_on_new_qos_event_callback` / `clear_on_new_qos_event_callback` | `Subscription#on_new_qos_event(type) { }` / `#clear_on_new_qos_event_callback(type)` | ✅ |
| `MessageInfo::get_rmw_message_info()` | `MessageInfo#source_timestamp`, `#received_timestamp`, `#publication_sequence_number`, `#reception_sequence_number`, `#publisher_gid`, `#from_intra_process?` | ✅ |
| callback subskrypcji z `MessageInfo` | `Node#create_subscription(...) { \|msg, info\| }` | ✅ |
| `Publisher::can_loan_messages()` / `borrow_loaned_message()` | `Publisher#can_loan_messages?` / `#borrow_loaned_message` → `LoanedMessage` | ✅ |
| `LoanedMessage::get()` / `is_valid()` / `release()`, `Publisher::publish(LoanedMessage&&)` | `LoanedMessage#get` / `#valid?` / `#release`, `Publisher#publish(loaned)` | ✅ |
| `Subscription::can_loan_messages()` | `Subscription#can_loan_messages?` | ✅ |
| `SerializedMessage` (`size`, `capacity`, `reserve`, `release_rcl_serialized_message`) | `RbROS2::SerializedMessage.new(data_or_capacity = nil)`, `#size` / `#capacity` / `#reserve` / `#release` (bajty) / `#to_s` | ✅ |
| `Serialization<T>::serialize_message` / `deserialize_message` | `RbROS2::Serialization.new(type).serialize_message(msg)` / `#deserialize_message(serialized)` | ✅ |
| `SubscriptionBase::take_serialized()` / `Publisher::publish(SerializedMessage)` | `Subscription#take_serialized` → `[serialized, info]` / `Publisher#publish(serialized)` | ✅ |
| `Node::create_generic_publisher` / `GenericPublisher::publish` / `publish_as_loaned_msg` | `Node#create_generic_publisher(topic, type, qos, options: nil)` → `GenericPublisher#publish` / `#publish_as_loaned_msg` | ✅ |
| `Node::create_generic_subscription` / `GenericSubscription` | `Node#create_generic_subscription(topic, type, qos, options: nil) { \|serialized(, info)\| }` | ✅ |
| `Node::create_generic_client(name, type, qos, group)` / `GenericClient` (`async_send_request`, `take_response`, `remove_pending_request`, `prune_*`, `wait_for_service`, `service_is_ready`) | `Node#create_generic_client(name, type, qos:, group:)` → `GenericClient` (te same nazwy) | ✅ |
| `ServiceBase::set_on_new_request_callback()` / `clear_on_new_request_callback()` | `Service#on_new_request { \|count\| }` / `#clear_on_new_request_callback` | ✅ |
| `ClientBase::set_on_new_response_callback()` / `clear_on_new_response_callback()` | `Client#on_new_response { \|count\| }` / `#clear_on_new_response_callback` | ✅ |
| `TimerBase::call()` / `execute_callback(data)` | `Timer#call` → `TimerCallData` lub `nil` / `#execute_callback(data)` | ✅ |
| `Waitable` (`is_ready`, `execute`, `take_data`, `add_to_wait_set`, `get_number_of_ready_*`, `set_on_ready_callback`) | `RbROS2::Waitable` — podklasa Ruby nadpisuje `#take_data` / `#execute(data)`; gotowość przez `#trigger` (wewnętrzny `GuardCondition`), `#number_of_ready_guard_conditions` | ✅ |
| `TypeAdapter` / `adapt_type<>` | n/d — mechanizm szablonów C++ | n/d |

### 0.7.0 — Time & introspection

| rclcpp (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `TimeSource(node, qos, use_clock_thread)` / `TimeSource(qos, use_clock_thread)` | `RbROS2::TimeSource.new(node = nil, qos: ClockQoS.new, use_clock_thread: true)` | ✅ |
| `TimeSource::attachNode` / `detachNode` | `TimeSource#attach_node(node)` / `#detach_node` | ✅ |
| `TimeSource::attachClock` / `detachClock` | `TimeSource#attach_clock(clock)` / `#detach_clock(clock)` | ✅ |
| `TimeSource::get_use_clock_thread` / `set_use_clock_thread` / `clock_thread_is_joinable` | `#use_clock_thread?` / `#use_clock_thread=` / `#clock_thread_is_joinable?` | ✅ |
| `TimeSource::get_use_sim_time()` | n/d — brak w Jazzy (parametr węzła `use_sim_time`) | n/d |
| `Clock::create_jump_callback(pre, post, threshold)` / `JumpHandler` / `rcl_jump_threshold_t` / `rcl_time_jump_t` | `Clock#create_jump_callback(threshold, pre:, post:)` → `JumpHandler`, `RbROS2::JumpThreshold`, `RbROS2::TimeJump` | ✅ |
| `SubscriptionOptions::topic_stats_options` / `topic_statistics::SubscriptionTopicStatistics` | `SubscriptionOptions#topic_stats_options` / `=` → `TopicStatisticsOptions` (`state`, `publish_topic`, `publish_period`, `qos`); statystyki publikowane jak w `rclcpp::create_subscription` | ✅ |
| `SubscriptionOptions::content_filter_options` / `ContentFilterOptions` | `SubscriptionOptions#content_filter_options` / `=` → `ContentFilterOptions` (`filter_expression`, `expression_parameters`) | ✅ |
| `Subscription::set_content_filter(expr, params)` / `get_content_filter()` / `is_cft_enabled()` | `Subscription#set_content_filter(expr, params = [])` / `#content_filter` / `#cft_enabled?` | ✅ |
| `Publisher/Subscription::get_network_flow_endpoints()` / `NetworkFlowEndpoint` | `#network_flow_endpoints` / `NetworkFlowEndpoint` (`transport_protocol`, `internet_protocol`, `transport_port`, `flow_label`, `dscp`, `internet_address`, `==`) | ✅ |
| `*Options::require_unique_network_flow_endpoints` | `#require_unique_network_flow_endpoints` / `=` (`:not_required`, `:strictly_required`, `:optionally_required`, `:system_default`) | ✅ |
| `Service/Client::configure_introspection(clock, qos, state)` | `#configure_introspection(clock, qos, state)` (`:off`, `:metadata`, `:contents`) | ✅ |
| `GenericClient::configure_introspection` | n/d — brak w Jazzy | n/d |
| `NodeOptions::enable_logger_service` — serwisy `get/set_logger_levels` | (z 0.1) + test integracyjny | ✅ |
| `node_interfaces::NodeTypeDescriptions` (serwis `~/get_type_description`) | `Node#node_type_descriptions_interface` → `NodeTypeDescriptionsInterface` | ✅ |

### 0.8.0 — Completeness

| rclcpp (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `Node::get_node_base_interface()` … `get_node_waitables_interface()` (10 interfejsów) | `Node#node_base_interface`, `#node_clock_interface`, `#node_graph_interface`, `#node_logging_interface`, `#node_timers_interface`, `#node_topics_interface`, `#node_services_interface`, `#node_parameters_interface`, `#node_time_source_interface`, `#node_waitables_interface` → `RbROS2::Node*Interface` (obiekt utrzymuje węzeł przy życiu) | ✅ |
| `NodeBaseInterface::get_name/get_namespace/get_fully_qualified_name/get_context` | `#name` / `#namespace` / `#fully_qualified_name` / `#context` | ✅ |
| `NodeBaseInterface::create_callback_group(type, automatically_add)` / `get_default_callback_group` / `callback_group_in_node` / `for_each_callback_group` | `#create_callback_group(type, automatically_add_to_executor_with_node: true)` / `#default_callback_group` / `#callback_group_in_node?(group)` / `#for_each_callback_group { \|g\| }` | ✅ |
| `NodeBaseInterface::get_associated_with_executor_atomic()` | `#associated_with_executor_atomic?` (bieżąca wartość `bool`) | ✅ |
| `NodeBaseInterface::get_notify_guard_condition()` / `get_shared_notify_guard_condition()` / `trigger_notify_guard_condition()` | `#shared_notify_guard_condition` → `GuardCondition` / `#trigger_notify_guard_condition` | ✅ |
| `NodeBaseInterface::get_use_intra_process_default()` / `get_enable_topic_statistics_default()` | `#use_intra_process_default?` / `#enable_topic_statistics_default?` | ✅ |
| `NodeBaseInterface::resolve_topic_or_service_name(name, is_service, only_expand)` | `#resolve_topic_or_service_name(name, is_service, only_expand: false)` | ✅ |
| `NodeBaseInterface::get_rcl_node_handle()` / `get_shared_rcl_node_handle()` | n/d — wskaźniki rcl | n/d |
| `NodeClockInterface::get_clock()` | `NodeClockInterface#clock` | ✅ |
| `NodeGraphInterface::get_*_names_and_types*`, `get_node_names*`, `count_*`, `get_graph_event`, `wait_for_graph_change`, `get_*_info_by_topic` | te same metody co `Node` (0.5) | ✅ |
| `NodeGraphInterface::notify_graph_change()` / `notify_shutdown()` / `count_graph_users()` | `#notify_graph_change` / `#notify_shutdown` / `#count_graph_users` | ✅ |
| `NodeGraphInterface::get_graph_guard_condition()` | n/d — wskaźnik rcl | n/d |
| `NodeLoggingInterface::get_logger()` / `get_logger_name()` / `create_logger_services(node_services)` | `#logger` / `#logger_name` / `#create_logger_services(node_services_interface)` | ✅ |
| `NodeTimersInterface::add_timer(timer, group)` | `#add_timer(timer, callback_group = nil)` | ✅ |
| `NodeTopicsInterface::add_publisher` / `add_subscription` / `resolve_topic_name` / `get_node_base_interface` / `get_node_timers_interface` | `#add_publisher(pub, group = nil)` / `#add_subscription(sub, group = nil)` / `#resolve_topic_name(name, only_expand: false)` / `#node_base_interface` / `#node_timers_interface` | ✅ |
| `NodeTopicsInterface::create_publisher` / `create_subscription` (`PublisherFactory`, `SubscriptionFactory`) | n/d — fabryki szablonowe C++; użyj `Node#create_publisher` / `#create_subscription` | n/d |
| `NodeServicesInterface::add_client` / `add_service` / `resolve_service_name` | `#add_client(client, group = nil)` / `#add_service(service, group = nil)` / `#resolve_service_name(name, only_expand: false)` | ✅ |
| `NodeParametersInterface` (`declare_parameter`, `undeclare_parameter`, `has_parameter`, `set_parameters`, `set_parameters_atomically`, `get_parameter(s)`, `describe_parameters`, `get_parameter_types`, `list_parameters`, `add_/remove_*_set_parameters_callback`) | te same metody co `Node` (0.4) | ✅ |
| `NodeParametersInterface::get_parameters_by_prefix(prefix, map)` / `get_parameter_overrides()` | `#get_parameters_by_prefix(prefix)` → `Hash<String, Parameter>` lub `nil` / `#parameter_overrides` | ✅ |
| `NodeParametersInterface::get_parameter(name, out)` | n/d — `#get_parameter(name)` | n/d |
| `NodeTimeSourceInterface` / `NodeTypeDescriptionsInterface` | `RbROS2::NodeTimeSourceInterface` / `NodeTypeDescriptionsInterface` (brak metod) | ✅ |
| `NodeWaitablesInterface::add_waitable` / `remove_waitable` | `#add_waitable(waitable, group = nil)` / `#remove_waitable(waitable, group = nil)` | ✅ |
| `RCLCPP_<LEVEL>_ONCE(logger, ...)` | `Logger#<level>_once(message)` | ✅ |
| `RCLCPP_<LEVEL>_EXPRESSION(logger, expr, ...)` | `Logger#<level>_expression(expression, message)` | ✅ |
| `RCLCPP_<LEVEL>_FUNCTION(logger, fn, ...)` | `Logger#<level>_function(callable, message)` | ✅ |
| `RCLCPP_<LEVEL>_SKIPFIRST(logger, ...)` | `Logger#<level>_skipfirst(message)` | ✅ |
| `RCLCPP_<LEVEL>_THROTTLE(logger, clock, ms, ...)` | `Logger#<level>_throttle(clock, duration_ms, message)` | ✅ |
| `RCLCPP_<LEVEL>_SKIPFIRST_THROTTLE(logger, clock, ms, ...)` | `Logger#<level>_skipfirst_throttle(clock, duration_ms, message)` | ✅ |
| `RCLCPP_<LEVEL>_STREAM*` (wszystkie warianty) | n/d — w Ruby interpolacja `String`; odpowiada wariantowi bez `_STREAM` | n/d |
| `exceptions::RCLErrorBase` (`ret`, `message`, `file`, `line`, `formatted_message`) | moduł `RbROS2::Exceptions::RCLErrorBase` (`#ret`, `#rcl_message`, `#file`, `#line`, `#formatted_message`) | ✅ |
| `exceptions::RCLError`, `RCLBadAlloc`, `RCLInvalidArgument`, `RCLInvalidROSArgsError`, `UnknownROSArgsError` (`unknown_ros_args`) | `RbROS2::Exceptions::*` o tych nazwach | ✅ |
| `exceptions::NameValidationError` (`name_type`, `name`, `error_msg`, `invalid_index`), `InvalidNodeNameError`, `InvalidNamespaceError`, `InvalidTopicNameError`, `InvalidServiceNameError` | `RbROS2::Exceptions::*` o tych nazwach | ✅ |
| `exceptions::ParameterNotDeclaredException`, `ParameterAlreadyDeclaredException`, `InvalidParameterValueException`, `InvalidParameterTypeException`, `UninitializedStaticallyTypedParameterException`, `ParameterUninitializedException`, `ParameterModifiedInCallbackException`, `ParameterImmutableException`, `InvalidParametersException` | `RbROS2::Exceptions::*` o tych nazwach | ✅ |
| `exceptions::InvalidNodeError`, `UnimplementedError`, `UnknownTypeError`, `InvalidEventError`, `EventNotRegisteredError`, `MissingGroupNodeException`, `InvalidQosOverridesException`, `QoSCheckCompatibleException` | `RbROS2::Exceptions::*` o tych nazwach | ✅ |
| `rclcpp::UnsupportedEventTypeException`, `rclcpp::ParameterTypeException`, `graph_listener::GraphListenerShutdownError` / `NodeAlreadyAddedError` / `NodeNotFoundError` | `RbROS2::UnsupportedEventTypeException`, `RbROS2::ParameterTypeException`, `RbROS2::GraphListener::*` | ✅ |
| `exceptions::throw_from_rcl_error(ret, prefix, ...)` | n/d — kody rcl niedostępne w Ruby | n/d |
| `QosOverridingOptions(policy_kinds, validation_callback, id)` / `with_default_policies` / `get_id` / `get_policy_kinds` / `get_validation_callback` | `RbROS2::QosOverridingOptions.new(policy_kinds = [], id: '') { \|qos\| result }` / `.with_default_policies(id: '') { }` / `#id` / `#policy_kinds` / `#validation_callback` | ✅ |
| `QosPolicyKind` / `qos_policy_kind_to_cstr` / `operator<<` | symbole `:depth`, `:reliability`, … / `RbROS2.qos_policy_kind_to_cstr(kind)` / n/d (`Symbol#to_s`) | ✅ |
| `QosCallbackResult` | `SetParametersResult` (wiadomość lub `Hash`) | ✅ |
| `rclcpp::ok`, `rclcpp::shutdown` z wieloma kontekstami (testy) | `test_context.rb` (`TestMultipleContexts`) | ✅ |

### 0.9.0 — API freeze

Od 0.9.0 publiczne API gemu jest zamrożone: do 1.0.0 dochodzą tylko
poprawki błędów, bez zmian nazw ani sygnatur.

| Zadanie | Status |
| --- | --- |
| Zamrożenie API, przegląd nazw względem `KNOWLEDGE.md` i konwencji Ruby (zmiany łamiące poniżej) | ✅ |
| 100% rdoc (każda metoda natywna ma wpis `:method:`), przykłady w `examples/` | ✅ |
| Testy integracyjne pub/sub/serwis/parametry między procesami (`test/integration/`) | ✅ |
| Wydajność: `examples/benchmark.rb` (konwersja wiadomości, pub/sub, serwis) | ✅ |
| Poprawki stabilności: rejestr callbacków chroni Proc przed GC; biblioteki typesupport żyją do końca procesu | ✅ |

Zmiany nazw w 0.9.0 (bez aliasów):

| Przed 0.9.0 | Od 0.9.0 | Powód |
| --- | --- | --- |
| `RbROS2::Executors::SingleThreaded` | `RbROS2::Executors::SingleThreadedExecutor` | nazwy klas jak w `rclcpp` |
| `RbROS2::Executors::MultiThreaded` | `RbROS2::Executors::MultiThreadedExecutor` | j.w. |
| `RbROS2::Executors::StaticSingleThreaded` | `RbROS2::Executors::StaticSingleThreadedExecutor` | j.w. |
| `RbROS2::Executors::Events` | `RbROS2::Executors::EventsExecutor` | j.w. |
| `InitOptions#shutdown_on_signal` | `InitOptions#shutdown_on_signal?` | wartość `bool` → predykat `?` |
| `Event#check` | `Event#check?` | j.w. |
| `NodeBaseInterface#associated_with_executor_atomic` | `#associated_with_executor_atomic?` | j.w. |
| `Node#has_parameter?`, `NodeParametersInterface#has_parameter?`, `SyncParametersClient#has_parameter?` | `#parameter?` | predykaty bez przedrostków `has_`/`is_` (Ruby Style Guide) |
| publiczne `AsyncParametersClient.native_on_parameter_event`, `QosOverridingOptions.native_with_default_policies` | prywatne | szczegóły implementacji |

### 1.0.0 — Stable

| Zadanie | Status |
| --- | --- |
| Weryfikacja: wszystkie wiersze tabeli `✅` / `n/d`; każda klasa i metoda z kolumny Ruby wierszy `✅` istnieje w zbudowanym gemie | ✅ |
| Przygotowanie wydania: wersja 1.0.0, `CHANGELOG.md`, metadane `rbros2.gemspec`, instalacja z RubyGems w `README.md` i `BUILDING_*.md` | ✅ |
| Publikacja gemu 1.0.0 na RubyGems, tag `v1.0.0`, GitHub release (kroki: `KNOWLEDGE.md`, „Wydania”) | ⬜ |

Od 1.0.0 publiczne API podlega [Semantic Versioning](https://semver.org/):
zmiany łamiące tylko w nowej wersji głównej.

## Wersje 1.x — pakiety towarzyszące `rclcpp`

Po 1.0.0 gem obejmuje kolejne pakiety z repozytorium `rclcpp` (Jazzy), każdy
w osobnej wersji pomocniczej (nowe API bez zmian łamiących API 1.0, SemVer).
Kolejność wynika z zależności:

1. **1.1.0 `rclcpp_action`** — zależy tylko od `rclcpp` (i `rcl_action`).
   Akcje są najczęściej używane, a 1.2 i 1.3 korzystają z nich w testach.
2. **1.2.0 `rclcpp_lifecycle`** — zależy tylko od `rclcpp`; po 1.1 można od
   razu sprawdzić serwer i klienta akcji na `LifecycleNode`.
3. **1.3.0 `rclcpp_components`** — kontener ładuje dowolne węzły (także
   `LifecycleNode` z 1.2) i potrzebuje executorów z 0.5, więc jest ostatni.

Przestrzenie nazw: `rclcpp_action::` → `RbROS2::Action::`,
`rclcpp_lifecycle::` → `RbROS2::Lifecycle::`, `rclcpp_components::` →
`RbROS2::Components::` (`KNOWLEDGE.md`). Wersja 1.x = 100% wierszy jej
sekcji `✅` lub `n/d`.

### 1.1.0 — Actions (`rclcpp_action`)

| rclcpp_action (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| typesupport akcji (`rosidl_typesupport_cpp::get_action_type_support_handle<ActionT>()`) | wewnętrznie w `RbROS2::ActionDefinition.load` (symbol z biblioteki typesupport, jak `MessageType`) | ✅ |
| Typy akcji (`ActionT::Goal` / `Result` / `Feedback`) | `RbROS2::ActionDefinition.load('pkg/action/Name')` → klasa z `::Goal`, `::Result`, `::Feedback` (klasy `Message`) | ✅ |
| `ActionT::Impl::*` (`SendGoalService`, `GetResultService`, `CancelGoalService`, `FeedbackMessage`, `GoalStatusMessage`) | n/d — typy wewnętrzne protokołu akcji, obsługiwane natywnie przez `Client` / `Server` | n/d |
| `rclcpp_action::create_server<ActionT>(node, name, handle_goal, handle_cancel, handle_accepted, options, group)` | `RbROS2::Action.create_server(node, action_type, name, handle_goal:, handle_cancel:, handle_accepted:, options: nil, group: nil)` → `Server` (callbacki: `Proc` / `lambda`) | ✅ |
| `create_server<ActionT>(node_base, node_clock, node_logging, node_waitables, name, ...)` | `RbROS2::Action.create_server(node_base_interface, node_clock_interface, node_logging_interface, node_waitables_interface, action_type, name, ...)` (`Node*Interface` z 0.8) | ✅ |
| `rcl_action_server_options_t` (`goal_service_qos`, `cancel_service_qos`, `result_service_qos`, `feedback_topic_qos`, `status_topic_qos`, `result_timeout`) | `RbROS2::Action::ServerOptions.new` — atrybuty o tych nazwach (`QoS`, `Duration`) | ✅ |
| `rcl_action_server_options_t::allocator` / `rcl_action_client_options_t::allocator` | n/d — alokator C | n/d |
| `Server::GoalCallback(uuid, goal)` | `handle_goal: ->(goal_id, goal) { :accept_and_execute }` | ✅ |
| `Server::CancelCallback(goal_handle)` | `handle_cancel: ->(goal_handle) { :accept }` | ✅ |
| `Server::AcceptedCallback(goal_handle)` | `handle_accepted: ->(goal_handle) { }` | ✅ |
| `GoalResponse` (`REJECT`, `ACCEPT_AND_EXECUTE`, `ACCEPT_AND_DEFER`) | `:reject`, `:accept_and_execute`, `:accept_and_defer` | ✅ |
| `CancelResponse` (`REJECT`, `ACCEPT`) | `:reject`, `:accept` | ✅ |
| `Server::Server(...)` (konstruktor publiczny, „użyj `create_server`”) | n/d — tylko przez `RbROS2::Action.create_server` (wymaga interfejsów węzła C++) | n/d |
| `ServerBase::EntityType` (`GoalService`, `ResultService`, `CancelService`, `Expired`) | `:goal_service`, `:result_service`, `:cancel_service`, `:expired` | ✅ |
| `ServerBase` / `ClientBase` jako `Waitable`: `get_number_of_ready_subscriptions/timers/clients/services/guard_conditions()` | `Server#number_of_ready_subscriptions` … `#number_of_ready_guard_conditions` (tak samo `Client`) | ✅ |
| `ServerBase` / `ClientBase::take_data()` / `take_data_by_entity_id(id)` / `execute(data)` | `#take_data` / `#take_data_by_entity_id(entity_type)` → `RbROS2::Action::WaitableData` (nieprzezroczyste) / `#execute(data)`; `WaitSet#add_waitable(server)` (0.6) | ✅ |
| `ServerBase` / `ClientBase::add_to_wait_set(rcl_wait_set_t&)` / `is_ready(rcl_wait_set_t&)` | n/d — struktura rcl; użyj `WaitSet` / executora | n/d |
| `ServerBase` / `ClientBase::set_on_ready_callback(cb)` / `clear_on_ready_callback()` | `#on_ready { \|count, entity_type\| }` / `#clear_on_ready_callback` (kolejkowane do dispatchera jak `on_new_message`) | ✅ |
| `ServerBase` chronione (`call_handle_goal_callback`, `call_handle_cancel_callback`, `create_goal_request`, `publish_status`, `publish_result`, `publish_feedback`, `notify_goal_terminal_state`, …) | n/d — szczegóły implementacji `Server<ActionT>`; „nie do użycia bezpośrednio” | n/d |
| `ServerGoalHandleBase::is_canceling()` / `is_active()` / `is_executing()` | `ServerGoalHandle#canceling?` / `#active?` / `#executing?` | ✅ |
| `ServerGoalHandle::publish_feedback(feedback)` | `ServerGoalHandle#publish_feedback(feedback)` | ✅ |
| `ServerGoalHandle::succeed(result)` / `abort(result)` / `canceled(result)` | `#succeed(result)` / `#abort(result)` / `#canceled(result)` | ✅ |
| `ServerGoalHandle::execute()` (po `ACCEPT_AND_DEFER`) | `#execute` | ✅ |
| `ServerGoalHandle::get_goal()` / `get_goal_id()` | `#goal` / `#goal_id` | ✅ |
| `~ServerGoalHandle` (anuluje cel bez stanu końcowego) | to samo przy zwolnieniu uchwytu przez GC | ✅ |
| `ServerGoalHandleBase` chronione (`_abort`, `_succeed`, `_cancel_goal`, `_canceled`, `_execute`, `try_canceling`) | n/d — wewnętrzne | n/d |
| `rclcpp_action::create_client<ActionT>(node, name, group, options)` | `RbROS2::Action.create_client(node, action_type, name, group: nil, options: nil)` → `Client` | ✅ |
| `create_client<ActionT>(node_base, node_graph, node_logging, node_waitables, name, group, options)` | `RbROS2::Action.create_client(node_base_interface, node_graph_interface, node_logging_interface, node_waitables_interface, action_type, name, ...)` | ✅ |
| `rcl_action_client_options_t` (`goal_service_qos`, `result_service_qos`, `cancel_service_qos`, `feedback_topic_qos`, `status_topic_qos`) | `RbROS2::Action::ClientOptions.new` — atrybuty o tych nazwach | ✅ |
| `ClientBase::action_server_is_ready()` | `Client#action_server_is_ready?` | ✅ |
| `ClientBase::wait_for_action_server(timeout)` | `Client#wait_for_action_server(timeout = nil)` (przerywalne, bez GVL) | ✅ |
| `ClientBase::EntityType` (`GoalClient`, `ResultClient`, `CancelClient`, `FeedbackSubscription`, `StatusSubscription`) | `:goal_client`, `:result_client`, `:cancel_client`, `:feedback_subscription`, `:status_subscription` | ✅ |
| `Client::SendGoalOptions` (`goal_response_callback`, `feedback_callback`, `result_callback`) | `RbROS2::Action::Client::SendGoalOptions.new` (= `RbROS2::Action::SendGoalOptions`) — atrybuty o tych nazwach (`Proc`) | ✅ |
| `Client::async_send_goal(goal, options)` | `Client#async_send_goal(goal, options = nil)` → `Future` (`ClientGoalHandle` lub `nil`, gdy cel odrzucony) | ✅ |
| `Client::async_get_result(goal_handle, result_callback)` | `Client#async_get_result(goal_handle) { \|wrapped_result\| }` → `Future` | ✅ |
| `Client::async_cancel_goal(goal_handle, cancel_callback)` | `Client#async_cancel_goal(goal_handle) { \|response\| }` → `Future` (`action_msgs/srv/CancelGoal` Response) | ✅ |
| `Client::async_cancel_all_goals(cancel_callback)` | `Client#async_cancel_all_goals { \|response\| }` → `Future` | ✅ |
| `Client::async_cancel_goals_before(stamp, cancel_callback)` | `Client#async_cancel_goals_before(time) { \|response\| }` → `Future` | ✅ |
| `Client::stop_callbacks(goal_handle)` / `stop_callbacks(goal_id)` | `Client#stop_callbacks(goal_handle_or_goal_id)` | ✅ |
| `ClientBase` chronione (`generate_goal_id`, `send_goal_request`, `send_result_request`, `send_cancel_request`, `handle_*`, `create_*`, `get_logger`) | n/d — szczegóły implementacji `Client<ActionT>` | n/d |
| `ClientGoalHandle::get_goal_id()` / `get_goal_stamp()` / `get_status()` | `ClientGoalHandle#goal_id` / `#goal_stamp` (`Time`) / `#status` (`Integer`, stałe `action_msgs/msg/GoalStatus`) | ✅ |
| `ClientGoalHandle::is_feedback_aware()` / `is_result_aware()` | `#feedback_aware?` / `#result_aware?` | ✅ |
| `ClientGoalHandle` prywatne (`set_feedback_callback`, `set_result_callback`, `async_get_result`, `invalidate`, …; `friend Client`) | n/d — prywatne | n/d |
| `ClientGoalHandle::WrappedResult` (`goal_id`, `code`, `result`) | `RbROS2::Action::ClientGoalHandle::WrappedResult#goal_id` / `#code` / `#result` | ✅ |
| `ResultCode` (`UNKNOWN`, `SUCCEEDED`, `CANCELED`, `ABORTED`) | `:unknown`, `:succeeded`, `:canceled`, `:aborted` | ✅ |
| `GoalUUID` (`std::array<uint8_t, 16>`) | `Array` 16 bajtów (jak `Publisher#gid`) | ✅ |
| `rclcpp_action::to_string(goal_id)` | `RbROS2::Action.to_string(goal_id)` (format szesnastkowy jak w C++) | ✅ |
| `std::less<GoalUUID>` / `std::hash<GoalUUID>` | n/d — `Array#<=>` / `Array#hash` | n/d |
| `rclcpp_action::convert(GoalUUID, rcl_action_goal_info_t*)` / `convert(rcl_action_goal_info_t, GoalUUID*)` | n/d — struktury rcl | n/d |
| `GoalStatus` / `GoalInfo` (aliasy `action_msgs/msg/*`) | `RbROS2::Action::GoalStatus` / `GoalInfo` (klasy `Message`) | ✅ |
| `DefaultActionStatusQoS` | `RbROS2::Action::DefaultActionStatusQoS.new` | ✅ |
| `exceptions::UnknownGoalHandleError` / `UnawareGoalHandleError` | `RbROS2::Action::Exceptions::UnknownGoalHandleError` / `UnawareGoalHandleError` (pochodne `RbROS2::Error`) | ✅ |
| `rclcpp_action::create_generic_client(node, name, type, group, options)` (Jazzy ≥ 28.1.18; starsze: kopia `GenericClient` w gemie) | `RbROS2::Action.create_generic_client(node, name, type, group: nil, options: nil)` → `GenericClient` | ✅ |
| `create_generic_client(node_base, node_graph, node_logging, node_waitables, name, type, ...)` | `RbROS2::Action.create_generic_client(node_base_interface, node_graph_interface, node_logging_interface, node_waitables_interface, name, type, ...)` | ✅ |
| `GenericClient` (`async_send_goal`, `async_get_result`, `async_cancel_*`, `stop_callbacks`, API `ClientBase`) | `RbROS2::Action::GenericClient` — te same metody co `Client` (cele i wyniki jako klasy `Message` typu akcji) | ✅ |
| `GenericClient::async_send_goal(goal, goal_size, options)` | `GenericClient#async_send_goal(goal, options = nil)` (`goal_size` n/d — rozmiar struktury C++) | ✅ |
| `GenericClient::async_send_goal(goal_request, options)` (żądanie z własnym id celu) | `GenericClient#async_send_goal(send_goal_request, options = nil)` — wiadomość `pkg/action/Name_SendGoal_Request` | ✅ |
| `GenericClient::SendGoalOptions` | `RbROS2::Action::GenericClient::SendGoalOptions` (= `RbROS2::Action::SendGoalOptions`) | ✅ |
| `GenericClientGoalHandle` (`get_goal_id`, `get_goal_stamp`, `get_status`, `is_feedback_aware`, `is_result_aware`, `WrappedResult`, `ResultCode`) | `RbROS2::Action::ClientGoalHandle` (wspólny dla obu klientów) | ✅ |
| `*_SharedPtr`, `RCLCPP_SMART_PTR_DEFINITIONS`, aliasy szablonowe (`Goal`, `Feedback`, `GoalHandle`, `*Callback`) | n/d — typy C++ | n/d |

| Zadanie | Status |
| --- | --- |
| Testy jednostkowe (`test/test_action_*.rb`) i integracyjne między procesami (klient/serwer, zgodność z `ros2 action send_goal`) | ✅ |
| `examples/action_server.rb`, `examples/action_client.rb`, rdoc, `CHANGELOG.md`, wydanie 1.1.0 | ✅ |

### 1.2.0 — Lifecycle (`rclcpp_lifecycle`)

| rclcpp_lifecycle (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `LifecycleNode(node_name, options, enable_communication_interface)` / `(node_name, namespace, options, enable_communication_interface)` | `RbROS2::Lifecycle::LifecycleNode.new(name, namespace = '', options: nil, enable_communication_interface: true)` | ✅ |
| `LifecycleNode::get_name/get_namespace/get_fully_qualified_name/get_logger/get_clock/now/get_node_options` | te same metody co `Node` (0.1) — wspólny moduł `RbROS2::NodeMethods` (`Node` i `LifecycleNode` go dołączają; `LifecycleNode` nie jest `Node`, jak w C++) | ✅ |
| `LifecycleNode::create_publisher<MsgT>(topic, qos, options)` | `LifecycleNode#create_publisher(msg_type, topic, qos, options: nil)` → `LifecyclePublisher` | ✅ |
| `LifecycleNode::create_subscription` / `create_wall_timer` / `create_timer` / `create_generic_publisher` / `create_generic_subscription` | te same metody co `Node` (0.2, 0.6); `create_wall_timer(period, group: nil)` bez `autostart` (brak w `LifecycleNode` Jazzy) | ✅ |
| `LifecycleNode::create_client(name, qos, group)` / `create_service(name, callback, qos, group)` | te same metody co `Node` (0.3) | ✅ |
| `LifecycleNode::create_client` / `create_service` z `rmw_qos_profile_t` (przestarzałe) | n/d — struktura rmw; użyj wariantu z `QoS` | n/d |
| `LifecycleNode::create_callback_group` / `for_each_callback_group` | te same metody co `Node` (0.5) | ✅ |
| `LifecycleNode` — parametry (`declare_parameter(s)`, `undeclare_parameter`, `has_parameter`, `set_parameter(s)`, `set_parameters_atomically`, `get_parameter(s)`, `get_parameter_or`, `describe_parameter(s)`, `get_parameter_types`, `list_parameters`, `add_/remove_*_set_parameters_callback`) | te same metody co `Node` (0.4; `#parameter?`); `declare_parameters(namespace, parameters)` bez `ignore_overrides` (brak w `LifecycleNode` Jazzy) | ✅ |
| `LifecycleNode` — graf (`get_node_names`, `get_topic_names_and_types`, `get_service_names_and_types(_by_node)`, `count_*`, `get_*_info_by_topic`, `get_graph_event`, `wait_for_graph_change`) | te same metody co `Node` (0.5); metody grafu spoza `LifecycleNode` (`get_client/publisher/subscriber_names_and_types_by_node`, `node_names_and_namespaces`, `node_names_with_enclaves`) i `create_generic_client`, `sub_namespace`, `create_sub_node` zostają tylko w `Node` | ✅ |
| `LifecycleNode::get_node_*_interface()` (11 interfejsów, z `get_node_type_descriptions_interface`) | `#node_*_interface` jak `Node` (0.8) | ✅ |
| przeciążenia przyjmujące interfejsy węzła (`rclcpp::spin(node->get_node_base_interface())`, `Executor::add_node`, `AsyncParametersClient`, `rclcpp_action::create_*`) | `RbROS2.spin*`, `RbROS2.spin_until_future_complete`, `RbROS2.create_timer`, `Executor#add_node` / `#remove_node` / `#add_callback_group` / `#spin_node_*`, `AsyncParametersClient.new` / `.on_parameter_event`, `SyncParametersClient.new`, `RbROS2::Action.create_*` przyjmują `LifecycleNode` | ✅ |
| `LifecycleNode::get_current_state()` | `#current_state` → `State` | ✅ |
| `LifecycleNode::get_available_states()` / `get_available_transitions()` / `get_transition_graph()` | `#available_states` / `#available_transitions` / `#transition_graph` → `Array` | ✅ |
| `LifecycleNode::trigger_transition(transition)` / `trigger_transition(transition_id)` | `#trigger_transition(transition_or_id)` → `State` | ✅ |
| `LifecycleNode::trigger_transition(transition, cb_return_code&)` / `(transition_id, cb_return_code&)` | `#trigger_transition(transition_or_id, with_return_code: true)` → `[State, Symbol]` (przeciążenie nierozróżnialne w Ruby) | ✅ |
| `LifecycleNode::configure()` / `cleanup()` / `activate()` / `deactivate()` / `shutdown()` | `#configure` / `#cleanup` / `#activate` / `#deactivate` / `#shutdown` → `State` | ✅ |
| j.w. z `cb_return_code&` | `#configure(with_return_code: true)` itd. → `[State, Symbol]` | ✅ |
| `LifecycleNode::register_on_configure/cleanup/shutdown/activate/deactivate/error(fn)` | `#register_on_configure { \|previous_state\| :success }` itd. | ✅ |
| `LifecycleNodeInterface::on_configure/on_cleanup/on_shutdown/on_activate/on_deactivate/on_error(previous_state)` (wirtualne, domyślnie `SUCCESS`) | podklasa Ruby nadpisuje `#on_configure(previous_state)` itd. (domyślnie `:success`); `LifecycleNode#on_activate` / `#on_deactivate` aktywują encje zarządzane — podklasa woła `super`. `StandardError` / `NotImplementedError` z callbacku = wyjątek `std::exception` w C++ (log, wynik `:error`) | ✅ |
| `LifecycleNodeInterface::CallbackReturn` (`SUCCESS`, `FAILURE`, `ERROR`) | `:success`, `:failure`, `:error` | ✅ |
| `LifecycleNode::add_managed_entity(entity)` / `add_timer_handle(timer)` (chronione) | `#add_managed_entity(entity)` / `#add_timer_handle(timer)` (chronione) | ✅ |
| usługi stanu (`~/change_state`, `~/get_state`, `~/get_available_states`, `~/get_available_transitions`, `~/get_transition_graph`) i topic `~/transition_event` (`enable_communication_interface`) | tworzone natywnie; test z `ros2 lifecycle` | ✅ |
| `State()` / `State(id, label)` | `RbROS2::Lifecycle::State.new(id = nil, label = nil)` (oba argumenty albo żaden) | ✅ |
| `State::id()` / `label()` / `operator=` / konstruktor kopiujący | `State#id` / `#label` / n/d (`#dup`) | ✅ |
| `State(rcl_lifecycle_state_t*)` / `reset()` / argument `allocator` | n/d — struktury rcl / alokator | n/d |
| `Transition(id, label)` / `Transition(id, label, start, goal)` | `RbROS2::Lifecycle::Transition.new(id, label = '', start_state = nil, goal_state = nil)` | ✅ |
| `Transition::id()` / `label()` / `start_state()` / `goal_state()` | `Transition#id` / `#label` / `#start_state` / `#goal_state` | ✅ |
| `Transition(rcl_lifecycle_transition_t*)` / `reset()` / argument `allocator` | n/d — struktury rcl / alokator | n/d |
| `ManagedEntityInterface::on_activate()` / `on_deactivate()` | `RbROS2::Lifecycle::ManagedEntityInterface` — podklasa Ruby nadpisuje `#on_activate` / `#on_deactivate` (bez nadpisania: `NotImplementedError`, jak metoda czysto wirtualna) | ✅ |
| `SimpleManagedEntity::on_activate()` / `on_deactivate()` / `is_activated()` | `RbROS2::Lifecycle::SimpleManagedEntity#on_activate` / `#on_deactivate` / `#activated?` | ✅ |
| `LifecyclePublisher::publish(msg)` / `publish(unique_ptr)` / `publish(LoanedMessage&&)` | `LifecyclePublisher#publish(msg_or_loaned)` — gdy nieaktywny: jednorazowe ostrzeżenie, brak publikacji | ✅ |
| `LifecyclePublisher` dziedziczy `rclcpp::Publisher<MessageT>` | `LifecyclePublisher < Publisher` (metody z 0.2 / 0.6) | ✅ |
| `LifecyclePublisher::on_activate()` / `on_deactivate()` / `is_activated()` | `#on_activate` / `#on_deactivate` / `#activated?` | ✅ |
| `PublisherOptionsWithAllocator<A>` / `SubscriptionOptionsWithAllocator<A>`, `*_SharedPtr`, alokatory | n/d — szablony / alokatory C++ (`PublisherOptions` / `SubscriptionOptions` z 0.2) | n/d |

| Zadanie | Status |
| --- | --- |
| Testy jednostkowe (`test/test_lifecycle_*.rb`) i integracyjne (`ros2 lifecycle set/get/list`, serwer akcji na `LifecycleNode`) | ✅ |
| `examples/lifecycle_talker.rb`, rdoc, `CHANGELOG.md`, wydanie 1.2.0 | ✅ |

### 1.3.0 — Components (`rclcpp_components`)

| rclcpp_components (C++) | RbROS2 (Ruby) | Status |
| --- | --- | --- |
| `ComponentManager(executor, node_name, node_options)` (podklasa `rclcpp::Node`) | `RbROS2::Components::ComponentManager.new(executor = nil, node_name = 'ComponentManager', options: nil)` (podklasa `Node`; domyślne opcje bez usług i zdarzeń parametrów jak w C++; executor trzymany słabo) | ✅ |
| `ComponentManager::get_component_resources(package_name, resource_index)` | `#get_component_resources(package_name, resource_index = 'rclcpp_components')` → `Array<[class_name, library_path]>` | ✅ |
| `ComponentManager::create_component_factory(resource)` | `#create_component_factory(resource)` → `NodeFactory` (komponent C++ ładowany przez `class_loader`) | ✅ |
| `ComponentManager::set_executor(executor)` | `#executor=` (executor trzymany słabo) | ✅ |
| `ComponentManager` pola chronione `executor_`, `node_wrappers_` | chronione `#executor` (słabo trzymany executor albo `nil`), `#node_wrappers` → `Hash{unique_id => NodeInstanceWrapper}` (kopia) | ✅ |
| `ComponentManager` pola chronione `unique_id_`, `loaders_`, `loadNode_srv_` / `unloadNode_srv_` / `listNodes_srv_` | n/d — stan wewnętrzny ładowania (`class_loader`, usługi); podklasa Ruby woła `super` | n/d |
| usługi `~/_container/load_node`, `~/_container/unload_node`, `~/_container/list_nodes` (`composition_interfaces`) | tworzone natywnie; test z `ros2 component load/unload/list` | ✅ |
| `ComponentManager` chronione wirtualne: `create_node_options(request)`, `add_node_to_executor(node_id)`, `remove_node_from_executor(node_id)`, `on_load_node`, `on_unload_node`, `on_list_nodes` | podklasa Ruby nadpisuje metody o tych nazwach (chronione) | ✅ |
| `ComponentManager::OnLoadNode` / `OnUnloadNode` / `OnListNodes` (przestarzałe) | n/d — użyj `on_load_node` / `on_unload_node` / `on_list_nodes` | n/d |
| `ComponentManagerIsolated<ExecutorT>` (dedykowany executor i wątek na komponent) | `RbROS2::Components::ComponentManagerIsolated.new(..., executor_class: Executors::SingleThreadedExecutor)` (klasy executorów z 0.5) | ✅ |
| `ComponentManagerIsolated::DedicatedExecutorWrapper` | n/d — szczegół implementacji (prywatne) | n/d |
| `ComponentManagerException` | `RbROS2::Components::ComponentManagerException` (pochodna `RbROS2::Error`) | ✅ |
| `NodeFactory::create_node_instance(options)` | `RbROS2::Components::NodeFactory` — podklasa Ruby nadpisuje `#create_node_instance(options)` → `NodeInstanceWrapper`; fabryki komponentów C++ wołane z Ruby | ✅ |
| `NodeFactoryTemplate<NodeT>` | `RbROS2::Components::NodeFactoryTemplate.new(node_class)` — `node_class.new(options)` (klasa węzła Ruby, także `LifecycleNode`) | ✅ |
| `NodeInstanceWrapper()` / `NodeInstanceWrapper(node_instance, getter)` | `NodeInstanceWrapper.new` (pusty) / `NodeInstanceWrapper.new(node)` (węzeł Ruby `Node` / `LifecycleNode`, utrzymywany przy życiu przez wrapper); getter `std::function` — n/d, w Ruby interfejs bazowy węzła | ✅ |
| `NodeInstanceWrapper::get_node_instance()` / `get_node_base_interface()` | `NodeInstanceWrapper#node_instance` (węzeł Ruby albo nieprzezroczysty `Components::NodeInstance` komponentu C++) / `#node_base_interface` | ✅ |
| `Executor::add_node(NodeBaseInterface::SharedPtr)` (i inne przeciążenia z interfejsem bazowym węzła) | `Executor#add_node` / `#remove_node` / `RbROS2.spin*` itd. przyjmują też `NodeBaseInterface` (np. komponentu z `NodeInstanceWrapper#node_base_interface`) | ✅ |
| `RCLCPP_COMPONENTS_REGISTER_NODE(class)` | n/d — rejestruje klasę C++ w `class_loader`; klasy Ruby nie da się załadować z biblioteki współdzielonej. W Ruby: `NodeFactoryTemplate` | n/d |
| CMake `rclcpp_components_register_node(s)` | n/d — CMake | n/d |
| programy `component_container`, `component_container_mt`, `component_container_isolated` | n/d — pliki wykonywalne, nie API; ten sam efekt daje `ComponentManager` + executor (przykład w `examples/`) | n/d |

| Zadanie | Status |
| --- | --- |
| Testy jednostkowe (`test/test_components_*.rb`) i integracyjne (załadowanie komponentu C++, np. `composition::Talker`, oraz węzła Ruby; `ros2 component`) | ✅ |
| `examples/component_container.rb`, rdoc, `CHANGELOG.md`, wydanie 1.3.0 | ✅ |
