---
title: Serwer akcji
summary: Udostępniasz akcję Fibonacci - długie zadanie z informacją o postępie, które klient może anulować.
---

Akcja (*action*) to długie zadanie: klient wysyła cel (*goal*), serwer
go przyjmuje lub odrzuca, w trakcie wysyła informację zwrotną
(*feedback*), a na końcu wynik (*result*). Klient może poprosić o
anulowanie celu.

Typ `example_interfaces/action/Fibonacci` ma cel `order`, a feedback i
wynik zawierają ciąg `sequence`.

## Kod

<!-- file: fibonacci_server.rb -->

## Jak to działa

- `RbROS2::ActionDefinition.load(...)` ładuje typ akcji z klasami `Goal`,
  `Result` i `Feedback`.
- `RbROS2::Action.create_server(node, typ, nazwa, handle_goal:, handle_cancel:, handle_accepted:)`
  przyjmuje trzy callbacki (jak `rclcpp_action::create_server`):
  - `handle_goal` decyduje o celu: `:accept_and_execute`,
    `:accept_and_defer` albo `:reject`;
  - `handle_cancel` decyduje o prośbie anulowania: `:accept` albo `:reject`;
  - `handle_accepted` dostaje uchwyt przyjętego celu (`ServerGoalHandle`).
- Zadanie wykonujemy w osobnym wątku Ruby, bo callbacki nie powinny
  blokować executora - inaczej serwer nie obsłużyłby prośby o anulowanie.
- Uchwyt celu: `goal` (cel), `publish_feedback`, `canceling?`,
  `executing?` oraz zakończenie: `succeed`, `abort` albo `canceled`
  z wynikiem jako `Hash` lub obiektem `Fibonacci::Result`.

## Uruchomienie

```bash
ruby fibonacci_server.rb
```

W drugim terminalu wyślij cel i obserwuj postęp:

```bash
ros2 action send_goal --feedback /fibonacci example_interfaces/action/Fibonacci '{order: 5}'
```

```text
Goal accepted with ID: ...

Feedback:
    sequence:
- 0
- 1
- 1
...
Result:
    sequence:
- 0
- 1
- 1
- 2
- 3
- 5

Goal finished with status: SUCCEEDED
```

Cel `order: 0` serwer odrzuca:

```bash
ros2 action send_goal /fibonacci example_interfaces/action/Fibonacci '{order: 0}'
```

```text
Goal was rejected.
```
