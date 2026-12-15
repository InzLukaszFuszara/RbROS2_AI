---
title: Własna pętla - spin_some i spin_once
summary: Obsługujesz callbacki we własnej pętli programu zamiast oddawać sterowanie blokującemu spin.
---

`RbROS2.spin` przejmuje sterowanie do końca programu. Czasem jednak masz
własną pętlę (np. pętlę gry, sterowania albo interfejsu) i chcesz tylko
co jakiś czas obsłużyć zaległe callbacki ROS.

## Kod

<!-- file: manual_loop.rb -->

## Jak to działa

- `RbROS2.spin_some(node)` wykonuje callbacki, które są gotowe w tej chwili,
  i od razu wraca.
- Własny executor daje więcej kontroli: `executor.spin_once(timeout)` czeka
  na **jeden** gotowy callback (najwyżej `timeout`) i go wykonuje.
- `RbROS2.sleep_for` daje middleware czas na dostarczenie wiadomości.
- Ten sam węzeł jest tu wydawcą i subskrybentem - wiadomości wysłane przez
  proces wracają do niego samego.

## Uruchomienie

```bash
ruby manual_loop.rb
```

```text
Krok 1: suma = 1
Krok 2: suma = 3
Krok 3: suma = 6
Krok 4: suma = 10
Krok 5: suma = 15
Po spin_once: suma = 115 (/numbers)
```

> Węzeł może być dodany tylko do jednego executora naraz. `RbROS2.spin_some`
> tworzy executor tymczasowy, dlatego dodajemy węzeł do własnego executora
> dopiero po pętli.
