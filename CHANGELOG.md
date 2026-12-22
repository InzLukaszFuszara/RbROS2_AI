# Changelog

All notable changes to the `rbros2` gem. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). API coverage per
release: [ROADMAP.md](ROADMAP.md).

## [Unreleased]

## [1.3.4] - 2026-12-22

### Fixed

- `NodeOptions#parameter_overrides=` accepts a Hash (name => value), as its
  documentation says; it raised `TypeError`.
- A Symbol, Integer or `nil` given where a String is expected (for example
  `append_parameter_override(:rate, 10)`) raises `TypeError`; it crashed the
  process (segmentation fault).

## [1.3.3] - 2026-12-17

### Added

- Gem metadata: the summary and description say what the gem does and which
  platforms are tested (x86_64-linux, aarch64-linux, Windows x64 with Ruby
  mswin and MSVC); `documentation_uri` points to the tutorials website
  (https://inzlukaszfuszara.github.io/RbROS2_AI/); new `keywords`,
  `supported_platforms`, `ruby_versions` and `ros_distribution` entries; the
  keywords are also listed at the end of the description (RubyGems search
  looks at the summary and description).
- `rake benchmark`; `examples/benchmark.rb` also measures a 64 KiB message
  and an action goal + result round trip, and runs in the Windows (Wine) workflow.
- Tutorials in `tutorials/` in English (`tutorials/en/`) and Polish
  (`tutorials/pl/`): 20 basic, 10 intermediate and 5 expert tutorials with
  runnable scripts, a bilingual React + Bootstrap website (`tutorials/site/`)
  and Cucumber acceptance tests (`tutorials/*/*/*/tutorial.feature`,
  `bundle exec cucumber` or `rake tutorials`) that run the same commands as
  the reader against ROS 2 Jazzy. Not part of the gem package.
- GitHub Actions workflow `.github/workflows/pages.yml` publishing the
  tutorials website on GitHub Pages (https://inzlukaszfuszara.github.io/RbROS2_AI/).
- The tutorial Cucumber tests run on Windows too (Git Bash; scenarios that
  press Ctrl-C are tagged `@ctrl_c` and skipped there).
- GitHub Actions workflow `.github/workflows/linux.yml`: compile, tests,
  tutorials and installation on Ubuntu 24.04 with ROS 2 Jazzy for Ruby 3.2,
  3.4 and 4.0. Ruby 4.0 (checked with 4.0.10) needs no changes to the gem.
- GitHub Actions workflow `.github/workflows/windows-wine.yml`: the Windows
  version is built and tested on Linux with Wine, MSVC (Visual Studio 2022
  Build Tools via msvc-wine), Ruby mswin 3.4 and 4.0 and the ROS 2 Jazzy
  binaries for Windows. The Windows runner workflow (`windows.yml`) runs
  only by hand (`workflow_dispatch`, official Ruby mswin, 4.0.10 by default)
  and is the only one that runs the tutorials on Windows.

### Changed

- `required_ruby_version` is `>= 3.2, < 4.1`, matching the Ruby versions
  tested in CI (3.2, 3.4 and 4.0); Ruby 3.1 (end of life) is no longer
  accepted.
- README: compatibility table (Ruby, platforms, ROS 2) and links to the
  tutorials website.
- RuboCop targets Ruby 3.2 (`TargetRubyVersion`), like the gemspec.
- `rclcpp_action` older than 28.1.18 is supported again: the extension then
  compiles a bundled copy of `rclcpp_action::GenericClient` (Apache-2.0,
  from the Jazzy branch of rclcpp), so the gem builds against the last ROS 2
  Jazzy binaries for Windows (`rclcpp_action` 28.1.16).
- `BUILDING_WINDOWS.md` is replaced by `BUILDING_WINE.md`: the Windows
  version (Ruby mswin, MSVC from Visual Studio 2022 Build Tools via msvc-wine,
  the ROS 2 Jazzy binaries for Windows) is built and tested on Linux with
  Wine, on Ubuntu 24.04 and on Bazzite (Distrobox), with the scripts of the
  `windows-wine.yml` workflow.
- `BUILDING_LINUX.md` describes running the tutorial Cucumber tests.

### Fixed

- Blocking `SyncParametersClient` calls can be interrupted (Ctrl-C,
  `Thread#raise`, `Timeout`): the interrupt cancels the executor the client
  spins. Before, a call without a time limit whose response never came (e.g.
  dropped by rmw_fastrtps) blocked the thread for good.
- The integration test of remote parameters calls with a 5 s limit and
  repeats unanswered calls (it hung `rake test` on Bazzite with Ruby 3.2.3).
- Every test has a time limit (`RBROS2_TEST_TIMEOUT`, 180 s by default,
  `test/watchdog.rb`): a test over it fails; a test that cannot be
  interrupted ends the run after 30 s more with the backtraces of all threads.
- Tutorial tests (Cucumber) on Windows with Ruby 4.0: the Gemfile adds
  `win32ole` there (no longer a default gem; `sys-uname` loads it).
- Integration tests and `examples/add_two_ints_client.rb` send a service
  request (or action goal) again when it is not answered in 5 s: a server in
  another process may not have discovered the client yet and rmw_fastrtps
  then drops the response (requests timed out on GitHub runners).
- `ros2 component` calls in the integration tests are stopped after 15 s and
  repeated (checking first whether a lost `load` did load the component): the
  CLI waits for a dropped response forever (Windows (Wine) run hung 300 s).
- Windows: the Ruby objects of wait set entities, lifecycle nodes, managed
  entities and component managers were not found from C++ (native addresses
  were Bignums, `long` is 32-bit there); the `ros2` CLI integration tests no
  longer hang and retry until the container is discovered.
- Build against rclcpp 28.1.16: `Timer#clock` without `TimerBase::get_clock`.
- Blocking calls (spinning, waiting for futures, sleeps) returned at once
  without doing anything when Ruby's timer interrupt flag was set, e.g.
  `spin_until_future_complete` returned `:interrupted`; seen on Windows.
- Windows (MSVC): crash when a Ruby exception was raised from native code
  (compiled with `/EHs` instead of `/EHsc`).
- Windows (MSVC) build: link every ROS 2 library the extension references
  directly (`rmw`, `tracetools`, `libstatistics_collector`,
  `rcl_interfaces__rosidl_typesupport_cpp`), undefine the `ERROR` macro of
  `<windows.h>` (breaks `CallbackReturn::ERROR`), compile with `/bigobj`,
  default to the binary install `C:/pixi_ws/ros2-windows`, and stop early
  with a clear message on RubyInstaller (MinGW) Ruby.
- Only the include directories of the ROS 2 packages the extension uses are
  added to the compiler command line.

## [1.3.2] - 2026-12-15

### Fixed

- Ruby callbacks requested by rclcpp threads (`MultiThreadedExecutor`,
  `EventsExecutor` timer thread, isolated component managers) ran one at a
  time in a single Ruby dispatcher thread, so callback groups had no effect
  on Ruby code: a callback waiting for another Ruby callback of the same
  process (e.g. a synchronous service call to a Ruby service of the same
  node) timed out. They now run in a pool of Ruby worker threads that grows
  while all workers are busy; callbacks of different groups, or of a
  reentrant group, run concurrently (interleaved by the GVL).
- `RbROS2.on_shutdown` / `Context#on_shutdown` callbacks could be lost on
  Ctrl-C: the rclcpp signal handler thread shuts the contexts down while
  Ruby handles `Interrupt`, and Ruby killed the dispatcher thread at exit
  before the callbacks ran. At exit the gem now waits for shutdowns in
  progress (and shuts down contexts with `shutdown_on_signal` when the
  program ends with an unhandled `Interrupt`). `RbROS2.shutdown` and
  `Context#shutdown` release the GVL, so they no longer deadlock with a
  concurrent shutdown waiting for a Ruby callback.

## [1.3.1] - 2026-12-15

### Fixed

- Crash when Ruby exits with live nodes (segmentation fault or
  `terminate called after throwing an instance of 'rbros2::RubyError'`):
  Ruby frees all objects at exit outside the GC, and `~Node` disabling the
  ROS time override called Ruby time jump callbacks whose procs may already
  be freed. Callbacks fired by destructors while Ruby frees objects are now
  skipped, at exit as during GC.
- Flaky `TestGraph#test_graph_event`: `rmw_fastrtps` shares one graph guard
  condition per context, so a context's `GraphListener` notifies only the
  first of its nodes with live graph events; the test uses its own context.

## [1.3.0] - 2026-12-15 — Components

Public API of `rclcpp_components` (ROS 2 Jazzy): every row of the 1.3.0
table in `ROADMAP.md` is implemented (`✅`) or marked as not applicable
(`n/d`). No breaking changes to the 1.x API.

### Added

- `RbROS2::Components::ComponentManager` (`rclcpp_components::ComponentManager`),
  a subclass of `RbROS2::Node`: the `~/_container/load_node`,
  `~/_container/unload_node` and `~/_container/list_nodes` services
  (`ros2 component load / unload / list`), `get_component_resources`,
  `create_component_factory` (C++ components through `class_loader`),
  `executor=`, protected `executor` and `node_wrappers`. Ruby subclasses
  override the virtual functions (`get_component_resources`,
  `create_component_factory`, protected `create_node_options`,
  `add_node_to_executor`, `remove_node_from_executor`, `on_load_node`,
  `on_unload_node`, `on_list_nodes`); `super` runs the C++ implementation.
- `Components::ComponentManagerIsolated` (`ComponentManagerIsolated<ExecutorT>`)
  with `executor_class:` (`SingleThreadedExecutor`, `MultiThreadedExecutor`,
  `StaticSingleThreadedExecutor`, `EventsExecutor`).
- `Components::NodeFactory` (Ruby subclasses override `create_node_instance`;
  factories of C++ components can be called from Ruby),
  `Components::NodeFactoryTemplate.new(node_class)` for Ruby nodes (including
  `Lifecycle::LifecycleNode`) with an `initialize(options)` constructor,
  `Components::NodeInstanceWrapper` (`node_instance`, `node_base_interface`),
  `Components::NodeInstance` and `Components::ComponentManagerException`.
- Example `examples/component_container.rb` (`--mt`, `--isolated`) loading C++
  and Ruby components; integration test with `ros2 component`.

### Changed

- `Executor#add_node` / `#remove_node`, `RbROS2.spin*` and the other methods
  taking a node also accept an `RbROS2::NodeBaseInterface`, like the
  `rclcpp` overloads taking `NodeBaseInterface::SharedPtr`.
- The native extension links `rclcpp_components` (`component_manager`, part
  of `ros-jazzy-ros-base`).

## [1.2.0] - 2026-12-15 — Lifecycle

Public API of `rclcpp_lifecycle` (ROS 2 Jazzy): every row of the 1.2.0 table
in `ROADMAP.md` is implemented (`✅`) or marked as not applicable (`n/d`). No
breaking changes to the 1.x API.

### Added

- `RbROS2::Lifecycle::LifecycleNode` (`rclcpp_lifecycle::LifecycleNode`):
  `current_state`, `available_states`, `available_transitions`,
  `transition_graph`, `trigger_transition`, `configure`, `cleanup`,
  `activate`, `deactivate`, `shutdown` (each with `with_return_code: true` for
  `[State, :success | :failure | :error]`), `register_on_configure` and the
  other `register_on_*` methods, overridable `on_configure`, `on_cleanup`,
  `on_shutdown`, `on_activate`, `on_deactivate`, `on_error`, protected
  `add_managed_entity` / `add_timer_handle`. The lifecycle services
  (`~/change_state`, `~/get_state`, ...) and `~/transition_event` work with
  `ros2 lifecycle` (`enable_communication_interface: false` disables them).
- The rest of the node API on `LifecycleNode` (topics, services, timers,
  parameters, graph, callback groups, node interfaces), as in C++; it can be
  spun, added to executors and used with parameter clients and
  `RbROS2::Action.create_*`.
- `Lifecycle::State`, `Lifecycle::Transition`,
  `Lifecycle::ManagedEntityInterface`, `Lifecycle::SimpleManagedEntity`
  (Ruby subclasses override `on_activate` / `on_deactivate`) and
  `Lifecycle::LifecyclePublisher` (a `Publisher` that publishes only while
  activated, created by `LifecycleNode#create_publisher`).
- `RbROS2::NodeMethods`: the module holding the methods shared by `Node` and
  `LifecycleNode` (`Node` includes it; its methods are unchanged).
- Example `examples/lifecycle_talker.rb`; integration test driving it with
  `ros2 lifecycle get/set/list/nodes`.

### Changed

- The native extension links `rclcpp_lifecycle` and `rcl_lifecycle` (part of
  `ros-jazzy-ros-base`).
- The topic statistics publisher of a subscription is created through node
  interfaces, as `rclcpp::create_subscription` does (no change for `Node`).

## [1.1.0] - 2026-12-15 — Actions

Public API of `rclcpp_action` (ROS 2 Jazzy): every row of the 1.1.0 table in
`ROADMAP.md` is implemented (`✅`) or marked as not applicable (`n/d`). No
changes to the 1.0 API.

### Added

- `RbROS2::ActionDefinition.load('pkg/action/Name')`: action types loaded at
  runtime, with `Goal`, `Result` and `Feedback` message classes.
- `RbROS2::Action.create_server` (node or node interfaces) with
  `handle_goal:`, `handle_cancel:` and `handle_accepted:` callbacks;
  `Action::Server` and `Action::ServerGoalHandle` (`publish_feedback`,
  `succeed`, `abort`, `canceled`, `execute`, `goal`, `goal_id`, `canceling?`,
  `active?`, `executing?`; a goal handle dropped without a terminal state is
  canceled when garbage collected, as in `rclcpp_action`).
- `RbROS2::Action.create_client` and `RbROS2::Action.create_generic_client`;
  `Action::Client` / `Action::GenericClient` (`async_send_goal`,
  `async_get_result`, `async_cancel_goal`, `async_cancel_all_goals`,
  `async_cancel_goals_before`, `stop_callbacks`, `wait_for_action_server`,
  `action_server_is_ready?`), `Action::SendGoalOptions`,
  `Action::ClientGoalHandle` with `WrappedResult`.
- Waitable API of servers and clients (`number_of_ready_*`, `take_data`,
  `take_data_by_entity_id`, `execute`, `on_ready`); servers and clients can be
  added to a `WaitSet`.
- `Action::ServerOptions`, `Action::ClientOptions`, `Action::DefaultActionStatusQoS`,
  `Action::GoalStatus` (with `STATUS_*`), `Action::GoalInfo`,
  `Action.to_string(goal_id)`, `Action::Exceptions::UnknownGoalHandleError` and
  `UnawareGoalHandleError`.
- Examples `examples/action_server.rb` and `examples/action_client.rb`;
  integration tests between processes and with `ros2 action send_goal`.

### Changed

- The native extension links `rclcpp_action` and `rcl_action` and requires
  `rclcpp_action` 28.1.18 or newer (current ROS 2 Jazzy;
  `rclcpp_action::GenericClient`).

### Fixed

- Crash at exit when an `RbROS2::Future` of a `GenericClient` (service) was
  freed after its client: `rclcpp::GenericClient` responses use the client in
  their deleter, so the future now keeps the client alive.
- `[BUG] object allocation during garbage collection phase` when a destructor
  run by the GC fired a Ruby callback (e.g. a time jump callback while a node
  with `use_sim_time` was freed): such callbacks are skipped.

## [1.0.0] - 2026-12-15

First stable release: every row of the `rclcpp` → Ruby table in
`ROADMAP.md` is implemented (`✅`) or marked as not applicable to Ruby
(`n/d`). The public API frozen in 0.9.0 is now covered by Semantic
Versioning: breaking changes only in a new major version.

### Added

- `CHANGELOG.md`.
- Gem metadata: description, homepage, source, changelog, documentation and
  bug tracker links; ROS 2 Jazzy listed in the gem requirements.

### Changed

- Installation guides and README describe installing the released gem
  (`gem install rbros2`).

## [0.9.0] - 2026-12-15 — API freeze

### Changed (breaking, no aliases)

- `Executors::SingleThreaded`, `MultiThreaded`, `StaticSingleThreaded`,
  `Events` renamed to `*Executor` (as in `rclcpp`).
- `InitOptions#shutdown_on_signal` → `#shutdown_on_signal?`,
  `Event#check` → `#check?`,
  `NodeBaseInterface#associated_with_executor_atomic` → `#associated_with_executor_atomic?`.
- `#has_parameter?` → `#parameter?` (`Node`, `NodeParametersInterface`,
  `SyncParametersClient`).
- Internal `native_*` singleton methods are private.

### Added

- Complete rdoc, including every native method.
- `examples/`: talker, listener, add_two_ints server and client, parameters,
  benchmark.
- Cross-process integration tests (`test/integration/`).

### Fixed

- Subscription callbacks could be garbage collected (callback registry did
  not mark its Procs).
- Crash at exit when futures outlived their message types (typesupport
  libraries now stay loaded for the process lifetime).

## [0.8.0] - 2026-12-15 — Completeness

### Added

- Node interfaces (`Node#node_*_interface`, `RbROS2::Node*Interface`).
- Logger variants: `_once`, `_expression`, `_function`, `_skipfirst`,
  `_throttle`, `_skipfirst_throttle`.
- `rclcpp` exception hierarchy as `RbROS2::Exceptions::*`.
- `QosOverridingOptions`, `QosPolicyKind`, `qos_overrides.*` parameters.
- Deferred service responses (`create_service(..., defer_response: true)`).
- Multiple contexts.

## [0.7.0] - 2026-12-15 — Time & introspection

### Added

- `TimeSource`, clock jump callbacks (`JumpThreshold`, `TimeJump`,
  `JumpHandler`).
- Topic statistics, content filtered subscriptions, network flow endpoints,
  service introspection, node type descriptions.

## [0.6.0] - 2026-12-15 — Low level

### Added

- `WaitSet`, `ThreadSafeWaitSet`, `WaitResult`, `GuardCondition`, Ruby
  waitables, memory strategies.
- `SerializedMessage`, `Serialization`, `MessageInfo`, loaned messages.
- QoS event callbacks and rmw listener callbacks.
- Generic publishers, subscriptions and clients; manual timer execution.

## [0.5.0] - 2026-12-15 — Executors & Graph

### Added

- Single-threaded, multi-threaded, static single-threaded and events
  executors with `ExecutorOptions`; callback groups.
- Context shutdown callbacks, `RbROS2.on_shutdown`.
- ROS graph queries, `TopicEndpointInfo`, graph events.

## [0.4.0] - 2026-12-15 — Parameters

### Added

- `Parameter`, `ParameterValue`, node parameter API with pre/on/post set
  callbacks, parameter overrides.
- `AsyncParametersClient`, `SyncParametersClient`, `ParameterEventHandler`,
  `ParameterEventsFilter`, `ParameterService`, YAML parameter maps.

## [0.3.0] - 2026-12-15 — Services

### Added

- `ServiceDefinition.load`, `Node#create_service`, `Node#create_client`,
  `Future`, `RbROS2.spin_until_future_complete`.

## [0.2.0] - 2026-12-15 — Topics

### Added

- Runtime message types (`Message.load`), publishers, subscriptions, QoS
  profiles, timers, `Rate` / `WallRate`, `spin`, `spin_some`, `spin_all`.

## [0.1.0] - 2026-12-15 — Core

### Added

- `init` / `shutdown`, `Context`, `InitOptions`, `NodeOptions`, `Node`,
  `Logger`, `Duration`, `Time`, `Clock`.

[Unreleased]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/v1.3.4...HEAD
[1.3.4]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/v1.3.3...v1.3.4
[1.3.3]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/v1.3.2...v1.3.3
[1.3.2]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/v1.3.1...v1.3.2
[1.3.1]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/compare/205e13b...v1.0.0
[0.9.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/pull/8
[0.8.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/pull/7
[0.7.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/pull/6
[0.6.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/pull/5
[0.5.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/pull/4
[0.4.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/pull/3
[0.3.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/pull/2
[0.2.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/pull/1
[0.1.0]: https://github.com/InzLukaszFuszara/RbROS2_AI/commit/918f91f
