---
title: Subskrybent (listener)
summary: Odbierasz wiadomości z tematu w bloku Ruby i kończysz program po trzech wiadomościach.
---

## Kod

<!-- file: listener.rb -->

## Jak to działa

- `create_subscription(StringMsg, 'chatter', 10) { |message| ... }` -
  blok jest callbackiem wywoływanym dla każdej odebranej wiadomości.
- Callbacki wykonują się wewnątrz `RbROS2.spin`, w wątku, który go wywołał.
- Po trzeciej wiadomości callback woła `RbROS2.shutdown`, więc `spin` wraca
  i program wypisuje podsumowanie.
- `subscription.topic_name` zwraca pełną nazwę tematu (`/chatter`).

## Uruchomienie

W pierwszym terminalu:

```bash
ruby listener.rb
```

W drugim terminalu publikuj wiadomości 5 razy na sekundę:

```bash
ros2 topic pub --rate 5 /chatter std_msgs/msg/String '{data: Cześć}'
```

```text
[INFO] [...] [listener]: Słucham na /chatter
[INFO] [...] [listener]: Usłyszałem: [Cześć]
[INFO] [...] [listener]: Usłyszałem: [Cześć]
[INFO] [...] [listener]: Usłyszałem: [Cześć]
Odebrano 3 wiadomości
```

Zamiast `ros2 topic pub` możesz uruchomić `talker.rb` z poprzedniego
tutorialu.
