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

Usługę udostępnia serwer z tutorialu
[Serwer usługi](#/pl/tutorial/basic/09-serwer-uslugi) (skopiowany do tego
katalogu jako `add_two_ints_server.rb`). Klient wywołuje ją z timera:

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

> Kod Ruby i tak wykonuje się w jednym wątku naraz (GVL). Czekanie
> (`wait_for`, `spin`) zwalnia GVL, a odpowiedź na żądanie bez bloku
> obsługuje sam `rclcpp`, bez kodu Ruby - dlatego tu wszystko działa.
> Uwaga: gem wykonuje callbacki Ruby z wątków executora po kolei, w jednym
> wątku „RbROS2 dispatcher”. Callback Ruby, który czeka na wynik **innego
> callbacku Ruby** w tym samym procesie (np. na serwer usługi napisany w Ruby
> w tym samym węźle), może więc czekać do timeoutu niezależnie od grup.
> Dlatego serwer działa tu w osobnym procesie.

## Uruchomienie

W pierwszym terminalu:

```bash
ruby add_two_ints_server.rb
```

W drugim:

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
