---
title: Timery
summary: Wywołujesz kod cyklicznie timerem, anulujesz go i kończysz pętlę spin z callbacku.
---

Programy ROS 2 są sterowane zdarzeniami: zamiast pętli `while` z `sleep`
rejestrujesz callbacki, a pętla `spin` wywołuje je, gdy nadejdzie ich czas.

## Kod

<!-- file: timers.rb -->

## Jak to działa

- `create_wall_timer(okres) { ... }` tworzy timer na zegarze monotonicznym.
  Okres to `RbROS2::Duration.new(sekundy, nanosekundy)` - tutaj 0,2 s.
- `RbROS2.spin(node)` blokuje program i obsługuje callbacki węzła, dopóki
  kontekst jest aktywny.
- Drugi timer (co 1 s) anuluje sam siebie (`stopper.cancel`), zatrzymuje
  szybki timer i woła `RbROS2.shutdown`, co kończy `spin`.
- `canceled?` mówi, czy timer jest anulowany. Anulowany timer można
  wznowić metodą `reset`.

> Przechowuj obiekt timera w zmiennej. Gdy przestaniesz się do niego
> odwoływać, Ruby może go zwolnić, a wraz z nim zniknie timer.

## Uruchomienie

```bash
ruby timers.rb
```

```text
[INFO] [...] [timer_demo]: Tik 1
[INFO] [...] [timer_demo]: Tik 2
[INFO] [...] [timer_demo]: Tik 3
[INFO] [...] [timer_demo]: Tik 4
[INFO] [...] [timer_demo]: Stop po 4 tikach
Szybki timer anulowany: true
```

Liczba tików może się różnić o jeden, zależnie od tego, który timer
wystartuje pierwszy.
