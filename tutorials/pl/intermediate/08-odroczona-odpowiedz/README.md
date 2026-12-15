---
title: Odroczona odpowiedź usługi
summary: Przyjmujesz żądania usługi od razu, a odpowiadasz później z innego callbacku, nie blokując executora.
---

Zwykły serwer usługi musi odpowiedzieć w callbacku. Gdy obliczenie trwa
długo albo zależy od innych zdarzeń, lepiej zapamiętać żądanie i
odpowiedzieć później - w `rclcpp` służą do tego callbacki z odroczoną
odpowiedzią.

## Kod

<!-- file: slow_service.rb -->

## Jak to działa

- `create_service(..., defer_response: true)` - blok dostaje
  `(request_id, request)` i **nie** wysyła odpowiedzi.
- `request_id` (`RbROS2::RequestId`) identyfikuje żądanie; jego
  `sequence_number` rośnie z każdym żądaniem klienta.
- `service.send_response(request_id, odpowiedź)` wysyła odpowiedź
  w dowolnym momencie - tutaj z timera co sekundę.
- Executor nie jest blokowany: w czasie oczekiwania obsługuje inne
  żądania i callbacki.

## Uruchomienie

```bash
ruby slow_service.rb
```

W drugim terminalu:

```bash
ros2 service call /slow_add example_interfaces/srv/AddTwoInts '{a: 7, b: 8}'
```

Odpowiedź `sum=15` przychodzi po chwili, a serwer loguje:

```text
[INFO] [...] [slow_adder]: Przyjęto żądanie 1: 7 + 8
[INFO] [...] [slow_adder]: Odpowiedziano na żądanie 1
```
