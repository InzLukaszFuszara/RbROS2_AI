---
title: Parametry innego węzła
summary: Odczytujesz, zmieniasz i listujesz parametry zdalnego węzła klientem SyncParametersClient.
---

Każdy węzeł udostępnia usługi parametrów (`get_parameters`,
`set_parameters`, `list_parameters`...). Klient parametrów wywołuje je za
ciebie - tak działa też `ros2 param`.

## Kod

Węzeł z konfiguracją robota:

<!-- file: robot_config.rb -->

Konfigurator:

<!-- file: configurator.rb -->

## Jak to działa

- `RbROS2::SyncParametersClient.new(node, '/robot_config')` - klient
  parametrów węzła `/robot_config`. Wersja synchroniczna sama obsługuje
  własny executor i czeka na odpowiedź (najwyżej `timeout`).
- `get_parameters(nazwy, timeout)` zwraca tablicę `RbROS2::Parameter`;
  `type` to typ (`:string`, `:double`, `:string_array`...).
- `set_parameters(lista, timeout)` zwraca wynik dla każdego parametru.
- `list_parameters(prefiksy, głębokość, timeout)` zwraca nazwy; głębokość
  `1` pomija parametry zagnieżdżone (z kropką w nazwie).
- Wersja asynchroniczna, `AsyncParametersClient`, zwraca obiekty `Future`
  i przyjmuje bloki - przydaje się wewnątrz callbacków.

## Uruchomienie

```bash
ruby robot_config.rb
```

W drugim terminalu:

```bash
ruby configurator.rb
```

```text
robot_name = "r2" (string)
wheel_radius = 0.05 (double)
sensors = ["lidar", "camera"] (string_array)
Zmiany udane: [true, true]
Parametry zdalnego węzła: robot_name, sensors, start_type_description_service, use_sim_time, wheel_radius
Nowy promień: 0.07
```

Zmianę widać też z terminala:

```bash
ros2 param get /robot_config robot_name
```

```text
String value is: r3
```
