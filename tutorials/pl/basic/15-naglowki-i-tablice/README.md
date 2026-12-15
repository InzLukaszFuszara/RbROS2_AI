---
title: Nagłówki, znaczniki czasu i tablice
summary: Publikujesz sensor_msgs/LaserScan z nagłówkiem i znacznikiem czasu, a subskrybent przetwarza tablicę pomiarów.
---

Wiadomości z czujników mają nagłówek `std_msgs/Header` ze znacznikiem
czasu (`stamp`) i nazwą układu współrzędnych (`frame_id`). Przetwarzamy
tu symulowany skaner laserowy.

## Kod

Udawany lidar:

<!-- file: scan_publisher.rb -->

Węzeł szukający najbliższej przeszkody:

<!-- file: nearest_obstacle.rb -->

## Jak to działa

- `header: { stamp: node.now.to_msg, frame_id: 'laser' }` - nagłówek podany
  jako `Hash`; `to_msg` zamienia `RbROS2::Time` na `builtin_interfaces/Time`.
- Pole `ranges` (tablica `float32[]`) przypisujesz zwykłą tablicą Ruby i tak
  samo je odczytujesz - działają `min`, `index`, `size`.
- `RbROS2::Time.from_msg(stamp)` zamienia znacznik z powrotem na `Time`, co
  pozwala policzyć wiek wiadomości.
- Dla danych z czujników używamy profilu `SensorDataQoS` (best effort,
  mała kolejka) - zgodnego po obu stronach.

## Uruchomienie

```bash
ruby scan_publisher.rb
```

W drugim terminalu:

```bash
ruby nearest_obstacle.rb
```

```text
[INFO] [...] [nearest_obstacle]: Ramka laser, 5 pomiarów, najbliżej 1.0 m pod kątem -90°, wiek OK
```
