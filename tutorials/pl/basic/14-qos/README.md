---
title: Jakość usług (QoS)
summary: Ustawiasz profil QoS z trwałością transient_local, aby spóźniony subskrybent dostał ostatnią wiadomość.
---

Profil QoS (*Quality of Service*) opisuje, jak dostarczać wiadomości:
ile ich buforować, czy gwarantować dostarczenie (`reliable` / `best_effort`),
czy zachować ostatnie wiadomości dla nowych subskrybentów
(`transient_local` / `volatile`). Profile wydawcy i subskrybenta muszą być
zgodne.

## Kod

Wydawca publikuje nazwę mapy **raz**, przy starcie:

<!-- file: map_publisher.rb -->

Subskrybent uruchamiany później:

<!-- file: late_subscriber.rb -->

## Jak to działa

- `RbROS2::QoS.new(1)` to profil „keep last 1”. Metody `reliable` i
  `transient_local` zmieniają polityki i zwracają ten sam obiekt, więc
  można je łączyć w łańcuch.
- Z trwałością `transient_local` wydawca przechowuje ostatnią wiadomość i
  wysyła ją każdemu nowemu subskrybentowi, który też ma `transient_local`.
- `actual_qos` zwraca profil faktycznie użyty przez middleware.
- Gem ma też gotowe profile: `SensorDataQoS`, `ServicesQoS`,
  `ParametersQoS`, `SystemDefaultsQoS`, `ClockQoS`, `BestAvailableQoS`.

## Uruchomienie

```bash
ruby map_publisher.rb
```

W drugim terminalu, nawet po dłuższej chwili:

```bash
ruby late_subscriber.rb
```

```text
[INFO] [...] [late_subscriber]: Subskrybuję /map_name
[INFO] [...] [late_subscriber]: Mapa: piętro 1
```

Z narzędziem `ros2` też trzeba poprosić o zgodny profil:

```bash
ros2 topic echo --once --qos-durability transient_local --qos-reliability reliable /map_name std_msgs/msg/String
```

> Sprawdź, co się stanie, gdy w `late_subscriber.rb` zamienisz
> `transient_local` na `durability_volatile`: subskrybent nie dostanie
> wiadomości wysłanej przed jego startem.
