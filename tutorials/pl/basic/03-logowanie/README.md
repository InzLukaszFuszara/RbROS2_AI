---
title: Logowanie
summary: Poziomy logowania, logger potomny i warianty makr rclcpp - _once, _skipfirst, _throttle.
---

## Kod

<!-- file: logging.rb -->

## Jak to działa

- Logger ma metody `debug`, `info`, `warn`, `error` i `fatal` - jak makra
  `RCLCPP_DEBUG` ... `RCLCPP_FATAL`.
- Domyślny poziom to `INFO`, więc pierwszy komunikat `debug` się nie
  pojawia. `logger.level = :debug` obniża próg, a `effective_level`
  zwraca poziom, który faktycznie obowiązuje.
- `get_child('motor')` tworzy logger potomny `logging_demo.motor` - wygodny
  do oznaczania podsystemów węzła.
- Warianty makr działają jak w C++, a ich stan jest pamiętany osobno dla
  każdego miejsca w kodzie:
  - `info_once` - tylko przy pierwszym wywołaniu,
  - `warn_skipfirst` - wszystkie poza pierwszym,
  - `info_throttle(clock, ms, tekst)` - nie częściej niż co `ms` milisekund.

## Uruchomienie

```bash
ruby logging.rb
```

Skrypt przekazuje `ARGV` do `RbROS2.init`, więc poziom możesz też ustawić
z wiersza poleceń, bez zmiany kodu - wtedy widać także pierwszy komunikat
`debug`:

```bash
ruby logging.rb --ros-args --log-level debug
```

Więcej o argumentach `--ros-args` w tutorialu
[Argumenty ROS i remapowanie](#/pl/tutorial/basic/08-argumenty-ros).
