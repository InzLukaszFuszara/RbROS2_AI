---
title: Zbiór oczekiwania (WaitSet)
summary: Sam czekasz na wiadomości i warunek strażnika w WaitSet, bez executora - z pełną kontrolą nad pętlą programu.
---

Executor ukrywa przed tobą mechanizm oczekiwania. `WaitSet` (odpowiednik
`rclcpp::WaitSet`) pozwala samemu zdecydować, na co czekasz i w jakiej
kolejności obsługujesz zdarzenia - przydatne w pętlach czasu rzeczywistego
i przy integracji z innymi pętlami zdarzeń.

## Kod

<!-- file: wait_set_loop.rb -->

## Jak to działa

- `RbROS2::WaitSet.new(subscriptions: [...], guard_conditions: [...])`
  tworzy zbiór. Są też `timers:`, `clients:`, `services:` i `waitables:`,
  a zbiór można zmieniać metodami `add_*` / `remove_*`.
- `wait(timeout)` zwraca `WaitResult`; `kind` to `:ready`, `:timeout` albo
  `:empty`.
- `next_ready_subscription` zwraca gotową subskrypcję (albo `nil`), a
  `subscription.take` - parę `[wiadomość, MessageInfo]` lub `nil`.
  Blok podany przy tworzeniu subskrypcji nie jest wtedy wywoływany.
- `GuardCondition` to ręcznie wyzwalane zdarzenie. `trigger` można wywołać
  z dowolnego wątku - tak inny wątek budzi pętlę.
- Wynik `wait` jest ważny do następnego `wait` (jak w `rclcpp`, który
  pozwala na jeden `WaitResult` naraz).

> `ThreadSafeWaitSet` to wersja bezpieczna przy zmianach zbioru z wielu
> wątków.

## Uruchomienie

```bash
ruby wait_set_loop.rb
```

W drugim terminalu:

```bash
ros2 topic pub --rate 2 /commands std_msgs/msg/String '{data: naprzód}'
```

```text
[INFO] [...] [wait_set_loop]: Czekam na zdarzenia
[INFO] [...] [wait_set_loop]: Polecenie: naprzód (seq 1)
[INFO] [...] [wait_set_loop]: Polecenie: naprzód (seq 2)
[WARN] [...] [wait_set_loop]: Alarm z innego wątku!
Odebrane polecenia: naprzód
```

Jeśli publikowanie zaczniesz później, zobaczysz też komunikaty
`Cisza (timeout)` - pętla nie blokuje się na zawsze.
