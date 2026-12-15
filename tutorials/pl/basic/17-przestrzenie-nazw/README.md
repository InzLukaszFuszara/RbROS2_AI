---
title: Przestrzenie nazw
summary: Sprawdzasz, jak węzeł rozwija nazwy względne, absolutne i prywatne oraz jak działają podwęzły.
---

Nazwy tematów i usług mogą być względne, absolutne albo prywatne. Dzięki
temu ten sam program uruchomisz dla kilku robotów, zmieniając tylko
przestrzeń nazw.

## Kod

<!-- file: names.rb -->

## Jak to działa

| Nazwa w kodzie | Rodzaj | Wynik dla węzła `/robot1/arm_controller` |
| --- | --- | --- |
| `status` | względna | `/robot1/status` |
| `/diagnostics` | absolutna | `/diagnostics` |
| `~/debug` | prywatna | `/robot1/arm_controller/debug` |

- `create_sub_node('gripper')` tworzy podwęzeł: ten sam węzeł ROS, ale nazwy
  względne trafiają do dodatkowej przestrzeni `gripper`.
- `node_base_interface.resolve_topic_or_service_name(nazwa, czy_usługa)`
  rozwija nazwę bez tworzenia wydawcy.

## Uruchomienie

```bash
ruby names.rb
```

```text
Względna:  status       -> /robot1/status
Absolutna: /diagnostics -> /diagnostics
Prywatna:  ~/debug      -> /robot1/arm_controller/debug
Podwęzeł:  gripper -> /robot1/gripper/state
Rozwinięcie nazwy usługi: /robot1/reset
```

Ten sam program w innej przestrzeni nazw:

```bash
ruby names.rb --ros-args -r __ns:=/robot2
```

```text
Względna:  status       -> /robot2/status
...
```

Remapowanie `__ns` zastępuje przestrzeń nazw podaną w kodzie.
