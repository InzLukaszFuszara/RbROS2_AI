# Changelog

All notable changes to the `rbros2` gem. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). API coverage per
release: [ROADMAP.md](ROADMAP.md).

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
