---
title: Własny Waitable
summary: Tworzysz własne źródło zdarzeń dla executora, zasilane zadaniami z innych wątków Ruby.
---

Executor czeka na subskrypcje, timery, usługi - i na obiekty `Waitable`.
Własny `Waitable` pozwala wpiąć w executor dowolne zdarzenie: dane z
urządzenia, kolejkę zadań, wynik obliczeń w tle.

## Kod

<!-- file: job_queue.rb -->

## Jak to działa

- Klasa dziedziczy po `RbROS2::Waitable`. Wewnętrzny warunek strażnika
  sygnalizuje gotowość - `trigger` budzi executor (z dowolnego wątku).
- Executor woła dwie metody:
  - `take_data` - pobiera dane do przetworzenia (tu: zadanie z kolejki),
  - `execute(data)` - przetwarza je w wątku executora, tak jak inne
    callbacki węzła.
- `node.node_waitables_interface.add_waitable(queue)` dodaje obiekt do
  domyślnej grupy callbacków węzła (drugi argument to opcjonalna grupa).
- Zadania z wątków nie muszą więc synchronizować się z kodem węzła - wykonują
  się po kolei, obok timera.

## Uruchomienie

```bash
ruby job_queue.rb
```

```text
[INFO] [...] [job_queue]: Zadanie z wątku 0 wykonane w executorze (1/3)
[INFO] [...] [job_queue]: Timer nadal działa
[INFO] [...] [job_queue]: Zadanie z wątku 1 wykonane w executorze (2/3)
[INFO] [...] [job_queue]: Timer nadal działa
[INFO] [...] [job_queue]: Zadanie z wątku 2 wykonane w executorze (3/3)
Wykonano 3 zadań
```
