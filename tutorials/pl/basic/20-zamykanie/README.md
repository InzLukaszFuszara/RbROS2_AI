---
title: Poprawne zamykanie programu
summary: Kończysz pętlę spin z kodu albo klawiszami Ctrl-C i sprzątasz zasoby w bloku ensure.
---

Program ROS 2 kończy się na dwa sposoby: sam wywołuje `RbROS2.shutdown`
albo użytkownik naciska Ctrl-C. W obu przypadkach warto posprzątać.

## Kod

<!-- file: graceful.rb -->

## Jak to działa

- `RbROS2.on_shutdown { ... }` rejestruje callback wywoływany przy
  zamykaniu kontekstu ROS 2 (`rclcpp::on_shutdown`).
- Gdy timer wywoła `RbROS2.shutdown`, `spin` kończy się normalnie.
- Ctrl-C (SIGINT) obsługuje `rclcpp`: zamyka kontekst, a `spin` zgłasza w
  Ruby wyjątek `Interrupt`. Przechwytujemy go, żeby program zakończył się
  bez komunikatu o błędzie i z kodem 0.
- Blok `ensure` wykonuje się w obu przypadkach - to najlepsze miejsce na
  sprzątanie. `RbROS2.shutdown if RbROS2.ok?` zamyka ROS 2 tylko wtedy,
  gdy nie jest jeszcze zamknięty.

> Przy Ctrl-C `rclcpp` wywołuje callbacki zamykania z własnego wątku
> obsługi sygnałów. Gem (od wersji 1.3.2) czeka na nie przed końcem
> programu, więc komunikat callbacku może pojawić się przed albo po
> komunikatach z `rescue` i `ensure`.

## Uruchomienie

Program, który sam kończy pracę po trzech krokach:

```bash
ruby graceful.rb 3
```

```text
[INFO] [...] [graceful]: Pracuję... (1)
[INFO] [...] [graceful]: Pracuję... (2)
[INFO] [...] [graceful]: Pracuję... (3)
Callback zamykania: kontekst zamknięty
Sprzątam: anuluję timer
Koniec, ok? = false
```

Program przerywany klawiszami Ctrl-C:

```bash
ruby graceful.rb
# po kilku komunikatach naciśnij Ctrl-C
```

```text
[INFO] [...] [graceful]: Pracuję... (2)
^C[INFO] [...] [rclcpp]: signal_handler(SIGINT/SIGTERM)
Callback zamykania: kontekst zamknięty
Otrzymano Ctrl-C
Sprzątam: anuluję timer
Koniec, ok? = false
```
