---
title: Zdarzenia QoS
summary: Reagujesz na przekroczenie terminu wiadomości (deadline) i na niezgodne profile QoS wydawcy i subskrybenta.
---

Polityki QoS to nie tylko ustawienia, ale i kontrakt. Middleware pilnuje
go i zgłasza zdarzenia: przekroczony termin (*deadline*), utratę żywotności
(*liveliness*), niezgodny profil (*incompatible QoS*), utracone wiadomości.
W systemach bezpieczeństwa to podstawa wykrywania awarii.

## Kod

<!-- file: qos_events.rb -->

## Jak to działa

- `QoS#deadline(Duration)` ustala maksymalny odstęp między wiadomościami.
  Wydawca obiecuje go dotrzymać, subskrybent go oczekuje.
- `SubscriptionOptions#event_callbacks=` i `PublisherOptions#event_callbacks=`
  przyjmują `Hash` zdarzenie => `Proc`. Zdarzenia: `:deadline`,
  `:liveliness`, `:incompatible_qos`, `:incompatible_type`, `:matched`, a
  dla subskrypcji także `:message_lost`.
- Callback dostaje `Hash` ze statusem, np. `total_count` i
  `total_count_change` dla terminu albo `last_policy_kind` dla niezgodności.
- Opcje przekazujesz argumentem `options:` do `create_subscription` /
  `create_publisher`.
- Wydawca `best_effort` nie może obsłużyć subskrybenta `reliable` - to
  niezgodność polityki `reliability`. Domyślne callbacki `rclcpp` też ją
  logują (ostrzeżenie `New subscription discovered...`).

## Uruchomienie

```bash
ruby qos_events.rb
```

```text
[ERROR] [...] [qos_events]: Niezgodne QoS, polityka: reliability
[WARN] [...] [qos_events]: New subscription discovered on topic '/heartbeat', requesting incompatible QoS. ...
[INFO] [...] [qos_events]: Puls: 1
[WARN] [...] [qos_events]: Wydawca nie dotrzymał terminu (1)
[WARN] [...] [qos_events]: Przekroczony termin! łącznie: 1
[WARN] [...] [qos_events]: Wydawca nie dotrzymał terminu (2)
[WARN] [...] [qos_events]: Przekroczony termin! łącznie: 2
...
```

Wiadomości przychodzą co sekundę, a termin to 300 ms - między kolejnymi
pulsami zdarzenie zgłasza się kilka razy.

> Zgodność dwóch profili sprawdzisz przed utworzeniem encji:
> `RbROS2.qos_check_compatible(profil_wydawcy, profil_subskrybenta)`.
