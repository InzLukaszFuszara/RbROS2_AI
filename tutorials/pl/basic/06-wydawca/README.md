---
title: Wydawca (talker)
summary: Publikujesz wiadomości na temacie chatter i podglądasz je narzędziem ros2 topic echo.
---

Tematy (*topics*) to kanały, na których węzły wymieniają wiadomości.
Wydawca (*publisher*) wysyła wiadomości, a dowolna liczba subskrybentów je
odbiera.

## Kod

<!-- file: talker.rb -->

## Jak to działa

- `create_publisher(StringMsg, 'chatter', 10)` tworzy wydawcę tematu
  `chatter`. Liczba `10` to głębokość kolejki (profil QoS „keep last 10”).
- Timer co 0,5 s tworzy wiadomość i wysyła ją metodą `publish`.
- `RbROS2.spin` działa do Ctrl-C. Obsługa sygnału `rclcpp` zamyka wtedy
  kontekst, a Ruby zgłasza `Interrupt`, który przechwytujemy, by zakończyć
  program bez komunikatu o błędzie.

## Uruchomienie

W pierwszym terminalu:

```bash
ruby talker.rb
```

W drugim terminalu (też po `source /opt/ros/jazzy/setup.bash`):

```bash
ros2 topic echo --once /chatter std_msgs/msg/String
```

```text
data: 'Hello World: 3'
---
```

Wróć do pierwszego terminala i zatrzymaj wydawcę klawiszami Ctrl-C.

> Inne przydatne polecenia: `ros2 topic list`, `ros2 topic info /chatter`,
> `ros2 topic hz /chatter`.
