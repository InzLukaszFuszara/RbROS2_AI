---
title: Czas i zegar
summary: Liczysz na Duration i Time, odczytujesz czas z zegara węzła i usypiasz program na zegarze ROS.
---

## Kod

<!-- file: time.rb -->

## Jak to działa

- `RbROS2::Duration.new(sekundy, nanosekundy)` to odcinek czasu. Obsługuje
  `+`, `-`, `*` i porównania; `seconds` zwraca liczbę zmiennoprzecinkową,
  `nanoseconds` - całkowitą.
- `node.now` zwraca `RbROS2::Time` z zegara węzła (`node.clock`). Zegar
  węzła jest typu `ros_time`: normalnie pokazuje czas systemowy, a w
  symulacji czas z tematu `/clock` (tutorial
  [Czas symulowany](#/pl/tutorial/expert/04-czas-symulowany)).
- Różnica dwóch `Time` to `Duration`.
- `clock.sleep_for(duration)` usypia na danym zegarze; `RbROS2.sleep_for`
  usypia na zegarze systemowym i budzi się przy zamknięciu ROS 2.
- `to_msg` zamienia czas na wiadomość `builtin_interfaces/msg/Time` - do
  pól `header.stamp`.
- `RbROS2::Clock.new(:steady_time)` to zegar monotoniczny, dobry do
  mierzenia odcinków czasu.

## Uruchomienie

```bash
ruby time.rb
```

```text
Pół sekundy: 0.5 s = 500000000 ns
Suma: 1.0 s, iloczyn: 1.5 s
Porównanie: true
Zegar węzła: ros_time
Minęło co najmniej 0.5 s: true
Znacznik builtin_interfaces/Time: sec=true, nanosec<1e9: true
Zegar monotoniczny: steady_time
```
