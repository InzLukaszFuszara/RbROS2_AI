---
title: Pierwszy węzeł
summary: Tworzysz węzeł ROS 2 w przestrzeni nazw, odczytujesz jego nazwy i logujesz pierwszy komunikat.
---

Węzeł (*node*) to podstawowa jednostka programu ROS 2: ma nazwę, może
publikować i subskrybować tematy, udostępniać usługi i parametry.

## Kod

<!-- file: my_node.rb -->

## Jak to działa

- `RbROS2::Node.new('my_node', 'demo')` tworzy węzeł `my_node` w przestrzeni
  nazw `/demo`. Drugi argument jest opcjonalny - bez niego węzeł trafia do `/`.
- `name`, `namespace` i `fully_qualified_name` to odpowiedniki metod
  `get_name()`, `get_namespace()` i `get_fully_qualified_name()` z `rclcpp`.
  W gemie gettery nie mają przedrostka `get_`, zgodnie z konwencją Ruby.
- `node.logger` zwraca logger węzła. Komunikaty trafiają na konsolę i do
  tematu `/rosout`, z nazwą loggera w nawiasach kwadratowych.

## Uruchomienie

```bash
ruby my_node.rb
```

```text
Nazwa: my_node
Przestrzeń nazw: /demo
Pełna nazwa: /demo/my_node
[INFO] [1765843200.123456789] [demo.my_node]: Węzeł gotowy
```

Zauważ, że nazwa loggera to `demo.my_node` - przestrzeń nazw i nazwa
węzła połączone kropką.
