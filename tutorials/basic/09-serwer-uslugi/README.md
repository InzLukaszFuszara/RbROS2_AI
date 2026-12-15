---
title: Serwer usługi
summary: Udostępniasz usługę AddTwoInts, która odpowiada na żądania, i wywołujesz ją z terminala.
---

Usługa (*service*) to wywołanie typu żądanie-odpowiedź: klient wysyła
żądanie, serwer je obsługuje i odsyła odpowiedź. Typ usługi
`example_interfaces/srv/AddTwoInts` ma żądanie z polami `a`, `b` i
odpowiedź z polem `sum`.

## Kod

<!-- file: add_two_ints_server.rb -->

## Jak to działa

- `create_service(typ, nazwa) { |request, response| ... }` tworzy serwer.
  Typ możesz podać jako nazwę (jak tutaj) albo klasę z
  `RbROS2::ServiceDefinition.load`.
- Blok dostaje żądanie i pustą odpowiedź. Wypełniasz odpowiedź, a gem
  wysyła ją po wyjściu z bloku.
- Serwer obsługuje żądania wewnątrz `RbROS2.spin`.

## Uruchomienie

W pierwszym terminalu:

```bash
ruby add_two_ints_server.rb
```

W drugim terminalu:

```bash
ros2 service call /add_two_ints example_interfaces/srv/AddTwoInts '{a: 2, b: 40}'
```

```text
requester: making request: example_interfaces.srv.AddTwoInts_Request(a=2, b=40)

response:
example_interfaces.srv.AddTwoInts_Response(sum=42)
```

Serwer zaloguje: `Żądanie: a=2 b=40, suma=42`.

> Listę usług pokaże `ros2 service list`, a typ usługi
> `ros2 service type /add_two_ints`.
