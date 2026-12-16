---
title: Zdarzenia parametrów
summary: Obserwujesz zmiany parametrów innych węzłów przez ParameterEventHandler.
---

Każda zmiana parametru jest publikowana na temacie `/parameter_events`.
`ParameterEventHandler` subskrybuje ten temat i wywołuje callbacki dla
interesujących cię parametrów - także w innych węzłach.

## Kod

Obserwowany węzeł to `speed_limiter.rb` z tutorialu
[Zmiana parametrów w locie](#/pl/tutorial/basic/12-zmiana-parametrow)
(skopiowany do tego katalogu). Obserwator:

<!-- file: param_watcher.rb -->

## Jak to działa

- `RbROS2::ParameterEventHandler.new(node)` tworzy obsługę zdarzeń.
- `add_parameter_callback(nazwa, węzeł)` wywołuje blok z
  `RbROS2::Parameter`, gdy dany parametr danego węzła się zmieni.
- `add_parameter_event_callback` dostaje każde zdarzenie
  (`rcl_interfaces/msg/ParameterEvent`); pomocnicza
  `ParameterEventHandler.get_parameters_from_event` wyciąga z niego
  nowe i zmienione parametry.
- Obie metody zwracają uchwyty, które trzeba przechowywać i na końcu
  wyrejestrować (`remove_parameter_callback`, `remove_parameter_event_callback`).

## Uruchomienie

W dwóch terminalach:

```bash
ruby speed_limiter.rb
```

```bash
ruby param_watcher.rb
```

W trzecim zmień parametr:

```bash
ros2 param set /speed_limiter max_speed 3.0
```

Obserwator wypisze:

```text
[INFO] [...] [param_watcher]: Węzeł /speed_limiter zmienił max_speed na 3.0
[INFO] [...] [param_watcher]: Zdarzenie z /speed_limiter: max_speed
```
