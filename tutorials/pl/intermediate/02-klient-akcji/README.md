---
title: Klient akcji
summary: Wysyłasz cel do serwera akcji i obsługujesz odpowiedź, postęp i wynik callbackami SendGoalOptions.
---

## Kod

Serwer z poprzedniego tutorialu jest skopiowany do tego katalogu
(`fibonacci_server.rb`). Klient:

<!-- file: fibonacci_client.rb -->

## Jak to działa

- `RbROS2::Action.create_client(node, typ, nazwa)` tworzy klienta akcji.
- `wait_for_action_server(timeout)` czeka na serwer i zwraca `true`/`false`.
- `RbROS2::Action::SendGoalOptions` zbiera trzy callbacki:
  - `goal_response_callback(goal_handle)` - uchwyt przyjętego celu albo
    `nil`, gdy serwer cel odrzucił;
  - `feedback_callback(goal_handle, feedback)` - każda informacja zwrotna;
  - `result_callback(wrapped)` - wynik: `wrapped.code` (`:succeeded`,
    `:aborted`, `:canceled`) i `wrapped.result`.
- `async_send_goal(goal, options)` wysyła cel; callbacki wykonują się w
  pętli `RbROS2.spin`, którą kończymy po otrzymaniu wyniku.

Ten sam przepływ można zapisać bez callbacków, czekając na obiekty
`Future` - pokazuje to `examples/action_client.rb` w repozytorium i
następny tutorial.

## Uruchomienie

```bash
ruby fibonacci_server.rb
```

W drugim terminalu:

```bash
ruby fibonacci_client.rb 6
```

```text
[INFO] [...] [fibonacci_client]: Cel przyjęty
[INFO] [...] [fibonacci_client]: Postęp: 1 (3 liczb)
...
[INFO] [...] [fibonacci_client]: Postęp: 8 (7 liczb)
[INFO] [...] [fibonacci_client]: Wynik (succeeded): 0 1 1 2 3 5 8
```

Cel spoza zakresu 1-40 zostanie odrzucony, a program zakończy się kodem 1:

```bash
ruby fibonacci_client.rb 99
```

```text
[INFO] [...] [fibonacci_client]: Cel odrzucony
```
