# language: pl
Funkcja: Własny Waitable
  Czytelnik dodaje do executora własne źródło zdarzeń zasilane z innych wątków.

  Scenariusz: Zadania z wątków wykonują się w executorze obok timera
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby job_queue.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Zadanie z wątku 0 wykonane w executorze (1/3)"
    Oraz wyjście zawiera "Zadanie z wątku 2 wykonane w executorze (3/3)"
    Oraz wyjście zawiera "Timer nadal działa"
    Oraz wyjście zawiera "Wykonano 3 zadań"
