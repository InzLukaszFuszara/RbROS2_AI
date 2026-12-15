---
title: Klient usługi
summary: Wywołujesz usługę z własnego programu - czekasz na serwer, wysyłasz żądanie i odbierasz odpowiedź.
---

## Kod

Serwer z poprzedniego tutorialu jest skopiowany do tego katalogu
(`add_two_ints_server.rb`). Klient:

<!-- file: add_two_ints_client.rb -->

## Jak to działa

- `RbROS2::ServiceDefinition.load(...)` ładuje typ usługi; klasy żądania i
  odpowiedzi to `AddTwoInts::Request` i `AddTwoInts::Response`.
- `wait_for_service(Duration.new(1))` czeka do sekundy na pojawienie się
  serwera i zwraca `true` albo `false`. Pętla `until` czeka więc dowolnie
  długo, informując o tym co sekundę.
- `async_send_request` wysyła żądanie i od razu zwraca obiekt `Future`.
- `RbROS2.spin_until_future_complete(node, future, timeout)` obsługuje
  węzeł, aż odpowiedź nadejdzie (`:success`), minie czas (`:timeout`) albo
  ROS 2 zostanie zamknięty (`:interrupted`).
- `future.get` zwraca odpowiedź.

## Uruchomienie

Najpierw klient - poczeka na serwer:

```bash
ruby add_two_ints_client.rb 20 22
```

```text
[INFO] [...] [add_two_ints_client]: Usługa niedostępna, czekam dalej...
```

W drugim terminalu uruchom serwer:

```bash
ruby add_two_ints_server.rb
```

Klient dostaje odpowiedź i kończy działanie:

```text
[INFO] [...] [add_two_ints_client]: 20 + 22 = 42
```

> Zamiast czekać na `Future`, możesz podać blok:
> `client.async_send_request(request) { |future| ... }` - zostanie
> wywołany w pętli `spin`, gdy nadejdzie odpowiedź.
