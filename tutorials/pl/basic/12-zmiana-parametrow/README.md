---
title: Zmiana parametrów w locie
summary: Walidujesz zmiany parametrów wysyłane przez ros2 param set i reagujesz na zaakceptowane wartości.
---

Parametry można zmieniać w działającym węźle. Węzeł decyduje, czy
zmianę przyjąć - callback walidujący może ją odrzucić z podaniem powodu.

## Kod

<!-- file: speed_limiter.rb -->

## Jak to działa

- `add_on_set_parameters_callback` rejestruje walidację. Blok dostaje
  tablicę zmienianych parametrów i zwraca wynik (`SetParametersResult`)
  jako `Hash`: `{ successful: true }` albo `{ successful: false, reason: '...' }`.
- `add_post_set_parameters_callback` wywołuje się po zaakceptowaniu zmian -
  to dobre miejsce na reakcję (np. zmianę limitu w sterowniku).
- Obie metody zwracają uchwyt. **Trzeba go przechowywać** - jak w `rclcpp`,
  porzucenie uchwytu wyrejestrowuje callback. Na końcu programu
  wyrejestrowujemy callbacki jawnie.

## Uruchomienie

W pierwszym terminalu:

```bash
ruby speed_limiter.rb
```

W drugim terminalu ustaw poprawną wartość:

```bash
ros2 param set /speed_limiter max_speed 2.5
```

```text
Set parameter successful
```

Węzeł zaloguje `Nowa wartość max_speed = 2.5`. Teraz wartość spoza zakresu:

```bash
ros2 param set /speed_limiter max_speed 9.0
```

```text
Setting parameter failed: max_speed musi być w zakresie 0..5
```

Wartość się nie zmieniła:

```bash
ros2 param get /speed_limiter max_speed
```

```text
Double value is: 2.5
```
