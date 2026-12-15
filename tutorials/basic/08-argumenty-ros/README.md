---
title: Argumenty ROS i remapowanie
summary: Przekazujesz argumenty wiersza poleceń do ROS 2 i bez zmiany kodu zmieniasz nazwę węzła, przestrzeń nazw i temat.
---

Programy ROS 2 przyjmują argumenty po `--ros-args`: remapowania (`-r`),
parametry (`-p`), poziom logowania. Aby działały, przekaż `ARGV` do
inicjalizacji.

## Kod

<!-- file: remapped_talker.rb -->

## Jak to działa

- `RbROS2.init_and_remove_ros_arguments([$PROGRAM_NAME, *ARGV])`
  inicjalizuje ROS 2 z argumentami i zwraca tablicę bez argumentów ROS.
  Pierwszy element to nazwa programu, tak jak `argv[0]` w C++.
- `args[1]` to pierwszy zwykły argument - liczba wiadomości do wysłania.
- Remapowania działają na nazwach w kodzie:
  - `-r __node:=gadula` zmienia nazwę węzła,
  - `-r __ns:=/robot` przenosi węzeł do przestrzeni nazw,
  - `-r chatter:=rozmowa` zmienia nazwę tematu.

## Uruchomienie

Bez argumentów ROS:

```bash
ruby remapped_talker.rb 2
```

```text
[INFO] [...] [talker]: Węzeł /talker publikuje na /chatter
Wysłano 2 wiadomości
```

Z remapowaniem:

```bash
ruby remapped_talker.rb 4 --ros-args -r __node:=gadula -r __ns:=/robot -r chatter:=rozmowa
```

```text
[INFO] [...] [robot.gadula]: Węzeł /robot/gadula publikuje na /robot/rozmowa
Wysłano 4 wiadomości
```

> `RbROS2.init([$PROGRAM_NAME, *ARGV])` też przyjmuje argumenty, ale
> nie zwraca listy bez argumentów ROS.
