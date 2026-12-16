---
title: Grupy callbacków i executor wielowątkowy
summary: Wywołujesz usługę synchronicznie z callbacku timera i widzisz, jak grupy callbacków chronią przed zakleszczeniem.
---

Częsty problem: w callbacku (np. timera) chcesz wywołać usługę i
**poczekać** na odpowiedź. Jeśli odpowiedź klienta musi zostać obsłużona
przez ten sam executor, który właśnie stoi w callbacku timera, nigdy nie
nadejdzie. Rozwiązaniem jest `MultiThreadedExecutor` i rozdzielenie
callbacków na grupy.

## Kod

Ten sam węzeł udostępnia usługę `add_two_ints` i wywołuje ją z timera:

<!-- file: sync_call_in_callback.rb -->

## Jak to działa

- `create_callback_group(:mutually_exclusive)` tworzy grupę, której
  callbacki nie wykonują się równolegle. Grupa `:reentrant` pozwala na
  równoległe wykonanie.
- Timer i klient trafiają do **różnych** grup przez argument `group:`.
- `MultiThreadedExecutor` obsługuje callbacki z różnych grup w kilku
  wątkach, więc gdy callback timera czeka na `future.wait_for`, inny wątek
  może przetworzyć odpowiedź klienta.
- `future.wait_for(timeout)` zwraca `:ready` albo `:timeout`.

> Kod Ruby i tak wykonuje się w jednym wątku naraz (GVL), ale czekanie
> (`wait_for`, `spin`) zwalnia GVL, a gem wykonuje callbacki Ruby z wątków
> executora w puli wątków Ruby (od wersji 1.3.2). Dzięki temu callback
> timera może czekać na odpowiedź usługi napisanej w Ruby w tym samym
> węźle - grupy callbacków działają tak jak w C++.

## Uruchomienie

```bash
ruby sync_call_in_callback.rb
```

```text
[INFO] [...] [callback_groups_demo]: Wątków executora: 4, usługa: /add_two_ints
[INFO] [...] [callback_groups_demo]: Wywołanie 1: ready -> 11
[INFO] [...] [callback_groups_demo]: Wywołanie 2: ready -> 12
[INFO] [...] [callback_groups_demo]: Wywołanie 3: ready -> 13
```

Liczba wątków zależy od liczby rdzeni procesora. Teraz umieść klienta w
grupie timera:

```bash
ruby sync_call_in_callback.rb one-group
```

```text
[INFO] [...] [callback_groups_demo]: Wywołanie 1: timeout -> -
[INFO] [...] [callback_groups_demo]: Wywołanie 2: timeout -> -
[INFO] [...] [callback_groups_demo]: Wywołanie 3: timeout -> -
```

Grupa wzajemnie wykluczająca się nie pozwala obsłużyć odpowiedzi, dopóki
trwa callback timera - każde wywołanie kończy się po 2 s timeoutem.
