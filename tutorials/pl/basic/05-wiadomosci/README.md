---
title: Wiadomości
summary: Ładujesz typy wiadomości w czasie działania, tworzysz je, porównujesz i serializujesz do CDR.
---

W C++ typy wiadomości są generowane podczas kompilacji pakietu. W `rbros2`
ładujesz je w czasie działania programu, podając nazwę typu - działa to dla
każdego pakietu wiadomości zainstalowanego w środowisku ROS 2.

## Kod

<!-- file: messages.rb -->

## Jak to działa

- `RbROS2::Message.load('geometry_msgs/msg/Twist')` zwraca klasę Ruby dla
  typu. Przypisz ją do stałej i używaj jak zwykłej klasy.
- Pola mają wartości domyślne z definicji `.msg` (tu `0.0`). Odczytujesz je
  i zmieniasz jak atrybuty: `twist.linear.x = 0.5`.
- Konstruktor przyjmuje argumenty słownikowe; wiadomości zagnieżdżone możesz
  podać jako `Hash`, a elementy tablic jako `Hash` albo obiekty wiadomości.
- `==` porównuje wartości pól, `to_h` zamienia wiadomość na `Hash`.
- `fields` opisuje pola typu (nazwa, typ, czy tablica).
- `serialize` zwraca bajty CDR (format przesyłany przez sieć), a
  `deserialize` odtwarza z nich wiadomość.

## Uruchomienie

```bash
ruby messages.rb
```

```text
Domyślnie: 0.0
Prędkość: 0.5 m/s, obrót: 1.2 rad/s
Równe: true
Hash: linear, angular -> x=0.5
Wierzchołków: 3
Pola Point: x, y, z
CDR: 52 bajtów
Po deserializacji równe: true
```

Ten skrypt nie wywołuje `RbROS2.init` - same wiadomości nie potrzebują
kontekstu ROS 2.

> Nazwę typu i jego pola sprawdzisz poleceniem
> `ros2 interface show geometry_msgs/msg/Twist`.
