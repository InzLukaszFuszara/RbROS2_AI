---
title: Anulowanie celu akcji
summary: Anulujesz długi cel po kilku komunikatach postępu, czekając na kolejne etapy przez obiekty Future.
---

## Kod

Serwer (`fibonacci_server.rb`) jak w tutorialu
[Serwer akcji](#/pl/tutorial/intermediate/01-serwer-akcji). Klient:

<!-- file: cancel_client.rb -->

## Jak to działa

- Każdy etap akcji zwraca `Future`, na który czekamy przez
  `RbROS2.spin_until_future_complete`:
  1. `async_send_goal` - future z uchwytem celu (`ClientGoalHandle`);
  2. `async_get_result(uchwyt)` - future z wynikiem;
  3. `async_cancel_goal(uchwyt)` - future z odpowiedzią na prośbę
     anulowania (`action_msgs/srv/CancelGoal_Response`).
- Callback postępu zapamiętuje uchwyt po trzecim komunikacie, a pętla
  `RbROS2.spin_some(node) until goal_handle` obsługuje węzeł do tego czasu.
- `goals_canceling` w odpowiedzi to lista celów, które serwer zaczął
  anulować.
- Serwer sprawdza `goal_handle.canceling?` w każdym kroku i kończy cel
  metodą `canceled` z częściowym wynikiem, więc kod wyniku to `:canceled`.

## Uruchomienie

```bash
ruby fibonacci_server.rb
```

W drugim terminalu:

```bash
ruby cancel_client.rb
```

```text
[INFO] [...] [cancel_client]: Postęp 1: 1
[INFO] [...] [cancel_client]: Postęp 2: 2
[INFO] [...] [cancel_client]: Postęp 3: 3
[INFO] [...] [cancel_client]: Prośba o anulowanie: 1 cel(e) w trakcie anulowania
[INFO] [...] [cancel_client]: Wynik (canceled): 6 liczb
```

Serwer zaloguje `Cel anulowany`.

Wartości postępu mogą się u ciebie przesunąć: serwer wysyła pierwszy
feedback zaraz po przyjęciu celu, a klient rejestruje callback postępu
dopiero po odebraniu odpowiedzi na cel, więc pierwszy komunikat bywa pominięty.

> Anulować wszystkie cele możesz metodą `async_cancel_all_goals`, a cele
> wysłane przed danym czasem - `async_cancel_goals_before(stamp)`.
