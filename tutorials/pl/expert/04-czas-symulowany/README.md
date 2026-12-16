---
title: Czas symulowany
summary: Sterujesz czasem węzła z tematu /clock, jak w symulatorze, i reagujesz na skoki czasu wstecz.
---

W symulacji czas płynie inaczej niż na zegarze ściennym: szybciej,
wolniej, może stanąć albo cofnąć się przy resecie świata. Węzeł z
parametrem `use_sim_time:=true` bierze czas z tematu `/clock`, a timery i
`node.now` używają tego czasu.

## Kod

Symulator czasu (przyspieszenie 10x, reset co 30 s czasu symulacji):

<!-- file: sim_clock.rb -->

Węzeł świadomy czasu symulowanego:

<!-- file: sim_aware.rb -->

## Jak to działa

- Parametr `use_sim_time` deklaruje każdy węzeł. Gdy jest `true`,
  `TimeSource` węzła subskrybuje `/clock` i ustawia zegar `ros_time`.
- `clock.wait_until_started(timeout)` czeka na pierwszą wiadomość z
  `/clock`; `ros_time_is_active?` mówi, czy zegar używa czasu z tematu.
- `node.create_timer(okres)` tworzy timer na zegarze węzła - przy czasie
  symulowanym 1 s ROS mija tu w 0,1 s rzeczywistej. `create_wall_timer`
  zawsze używa zegara monotonicznego.
- `clock.create_jump_callback(JumpThreshold.new(...), pre:, post:)`
  rejestruje callbacki skoków czasu. `min_backward` (ujemny) to próg skoku
  wstecz, `min_forward` - do przodu, `on_clock_change` - włączenie lub
  wyłączenie czasu symulowanego. `post` dostaje `TimeJump` z `delta`.
  Zwrócony `JumpHandler` trzeba przechowywać.

## Uruchomienie

```bash
ruby sim_clock.rb
```

W drugim terminalu:

```bash
ruby sim_aware.rb --ros-args -p use_sim_time:=true
```

```text
[INFO] [...] [sim_aware]: Czas symulowany aktywny: true
[INFO] [...] [sim_aware]: Czas ROS: 1017.3 s
...
[WARN] [...] [sim_aware]: Skok czasu o -29.9 s
[INFO] [...] [sim_aware]: Czas ROS: 1001.0 s
Tyknięć na sekundę rzeczywistą: więcej niż 3
```

Bez `use_sim_time` ten sam program używa czasu systemowego - timer tyka
raz na sekundę, a skok czasu nie wystąpi:

```bash
ruby sim_aware.rb
```

```text
[INFO] [...] [sim_aware]: Czas symulowany aktywny: false
...
Tyknięć na sekundę rzeczywistą: mniej niż 3
```
