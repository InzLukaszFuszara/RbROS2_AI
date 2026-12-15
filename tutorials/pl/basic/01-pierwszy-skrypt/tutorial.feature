# language: pl
Funkcja: Pierwszy skrypt
  Czytelnik instaluje gem, uruchamia pierwszy skrypt i widzi cykl życia ROS 2.

  Scenariusz: Skrypt inicjalizuje i zamyka ROS 2
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby hello.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście pasuje do wzorca "rbros2 \d+\.\d+\.\d+"
    Oraz wyjście zawiera "ROS 2 działa: true"
    Oraz wyjście zawiera "Po shutdown: false"
