---
title: Wiadomości generyczne i serializowane
summary: Budujesz przekaźnik tematów dowolnego typu, który przesyła wiadomości w postaci CDR bez deserializacji.
---

Narzędzia takie jak `ros2 bag` czy mosty sieciowe nie znają typów
wiadomości z góry. Wydawca i subskrybent generyczny pracują na bajtach
CDR (`SerializedMessage`), a typ podajesz jako tekst.

## Kod

<!-- file: topic_relay.rb -->

## Jak to działa

- `create_generic_subscription(temat, typ, qos) { |serialized| ... }` -
  blok dostaje `RbROS2::SerializedMessage` (bajty CDR); `size` to ich liczba.
- `create_generic_publisher(temat, typ, qos)` publikuje takie bajty bez
  żadnej konwersji - przekaźnik jest więc szybki i działa dla każdego typu.
- Gdy chcesz zajrzeć do środka, `Message.load(typ).deserialize(bajty)`
  zamienia bajty na wiadomość (`serialized.to_s` zwraca je jako `String`),
  a `inspect` pokazuje jej pola.
- Dwie subskrypcje tego samego tematu w jednym węźle dostają te same
  wiadomości niezależnie.

## Uruchomienie

```bash
ruby topic_relay.rb /in /out geometry_msgs/msg/Point
```

W drugim terminalu publikuj na wejściu:

```bash
ros2 topic pub --rate 5 /in geometry_msgs/msg/Point '{x: 1.5, y: 2.0}'
```

```text
[INFO] [...] [topic_relay]: Przekazano 28 bajtów (1)
[INFO] [...] [topic_relay]: Podgląd: #<geometry_msgs/msg/Point x=1.5, y=2.0, z=0.0>
```

W trzecim sprawdź wyjście:

```bash
ros2 topic echo --once /out geometry_msgs/msg/Point
```

```text
x: 1.5
y: 2.0
z: 0.0
---
```

28 bajtów to 4 bajty nagłówka CDR i trzy liczby `float64`.
