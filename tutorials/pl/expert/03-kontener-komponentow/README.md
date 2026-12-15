---
title: Kontener komponentów
summary: Uruchamiasz kontener komponentów, który ładuje do jednego procesu komponent C++ i komponent napisany w Ruby.
---

Komponenty (`rclcpp_components`) to węzły ładowane w czasie działania do
wspólnego procesu - kontenera. Oszczędza to zasoby i pozwala na
komunikację wewnątrzprocesową. Kontener z `rbros2` ładuje zarówno
komponenty C++ (z indeksu ament), jak i klasy węzłów Ruby.

Ten tutorial wymaga pakietu z przykładowymi komponentami C++:

```bash
sudo apt install ros-jazzy-composition
```

## Kod

<!-- file: container.rb -->

## Jak to działa

- `RbROS2::Components::ComponentManager` to węzeł `/ComponentManager` z
  usługami `~/_container/load_node`, `unload_node` i `list_nodes`, z których
  korzysta `ros2 component`.
- Komponent Ruby to podklasa `RbROS2::Node` z konstruktorem
  `initialize(options)`, który dostaje `NodeOptions` (nazwy, remapowania,
  parametry z żądania załadowania).
- Nadpisane metody decydują, skąd brać komponenty:
  - `get_component_resources(pakiet)` zwraca listę `[nazwa_klasy, ścieżka]`;
    dla nieznanych pakietów `super` szuka w indeksie ament (komponenty C++);
  - `create_component_factory(zasób)` zwraca fabrykę -
    `NodeFactoryTemplate.new(Echo)` dla klasy Ruby albo `super` dla C++.
- Wszystkie komponenty obsługuje executor kontenera. `ComponentManagerIsolated`
  daje każdemu komponentowi własny executor i wątek.

## Uruchomienie

```bash
ruby container.rb
```

W drugim terminalu załaduj komponent Ruby i komponent C++:

```bash
ros2 component load /ComponentManager ruby_tutorial ruby_tutorial::Echo
ros2 component load /ComponentManager composition composition::Talker
```

```text
Loaded component 1 into '/ComponentManager' container node as '/echo'
Loaded component 2 into '/ComponentManager' container node as '/talker'
```

Talker z C++ publikuje na `/chatter`, a Echo z Ruby odbiera to w tym samym
procesie i publikuje wielkimi literami:

```bash
ros2 topic echo --once /echo std_msgs/msg/String
ros2 component list
ros2 component unload /ComponentManager 2
```

```text
data: 'HELLO WORLD: 3'
---
/ComponentManager
  1  /echo
  2  /talker
Unloaded component 2 from '/ComponentManager' container node
```
