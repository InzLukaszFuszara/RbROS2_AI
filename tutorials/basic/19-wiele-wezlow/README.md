---
title: Wiele węzłów w jednym procesie
summary: Dodajesz dwa węzły do jednego executora - czujnik i monitor komunikują się w obrębie procesu.
---

Program może zawierać wiele węzłów. Wszystkie obsługuje jeden executor -
obiekt, który czeka na zdarzenia i wywołuje callbacki.

## Kod

<!-- file: two_nodes.rb -->

## Jak to działa

- `RbROS2::Executors::SingleThreadedExecutor` wykonuje callbacki po kolei,
  w wątku, który wywołał `spin`.
- `add_node` dodaje węzeł do executora. Executor trzyma węzły „słabo”
  (jak w `rclcpp`), więc węzły trzeba przechowywać w zmiennych.
- `executor.spin` działa, aż ROS 2 zostanie zamknięty.
- Komunikacja między węzłami jednego procesu idzie przez middleware tak
  samo jak między procesami - kod węzłów nie zależy od tego, gdzie działają.

Dostępne executory: `SingleThreadedExecutor`, `MultiThreadedExecutor`,
`StaticSingleThreadedExecutor` i `EventsExecutor`.

## Uruchomienie

```bash
ruby two_nodes.rb
```

```text
[INFO] [...] [monitor]: Temperatura: 21.5 °C
[INFO] [...] [monitor]: Temperatura: 22.0 °C
[INFO] [...] [monitor]: Temperatura: 23.5 °C
Średnia: 22.33 °C z /temperature
```
