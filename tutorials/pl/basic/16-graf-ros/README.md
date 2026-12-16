---
title: Graf ROS
summary: Odczytujesz z grafu ROS listę węzłów, tematy z typami oraz liczbę i profile wydawców i subskrybentów.
---

Graf ROS to wszystkie węzły i ich połączenia widoczne w sieci. Węzeł może
go przeglądać - tak działają narzędzia `ros2 node list` czy
`ros2 topic info`.

## Kod

<!-- file: graph_explorer.rb -->

## Jak to działa

- `count_subscribers('status')` i `count_publishers('status')` liczą
  uczestników tematu. Węzły odkrywają się nawzajem asynchronicznie, więc
  program czeka w pętli z `RbROS2.sleep_for`, aż subskrybent pojawi się razem
  z nazwą swojego węzła (DDS może ogłosić uczestnika tematu przed węzłem, do
  którego należy; do tego czasu nazwa to `_NODE_NAME_UNKNOWN_`).
- `node_names` zwraca pełne nazwy wszystkich węzłów w grafie.
- `topic_names_and_types` zwraca `Hash` nazwa tematu => tablica typów.
- `get_subscriptions_info_by_topic` zwraca szczegóły każdego subskrybenta
  (`TopicEndpointInfo`): nazwę węzła, przestrzeń nazw, typ i profil QoS.

## Uruchomienie

```bash
ruby graph_explorer.rb
```

```text
[INFO] [...] [graph_explorer]: Czekam na subskrybenta /status...
```

W drugim terminalu uruchom subskrybenta:

```bash
ros2 topic echo /status std_msgs/msg/String
```

Program wypisze graf i zakończy się:

```text
Wydawców /status: 1, subskrybentów: 1
Węzły: /_ros2cli_12345, /graph_explorer
Typ /status: std_msgs/msg/String
Subskrybent: /_ros2cli_12345 (reliable)
```

Nazwa węzła narzędzia `ros2` zawiera numer procesu, więc u ciebie będzie inna.
QoS może też być `best_effort`: `ros2 topic echo` dopasowuje się do wydawców,
których już widzi (tu `reliable`), a w przeciwnym razie używa profilu
`sensor_data`, czyli `best_effort`.
