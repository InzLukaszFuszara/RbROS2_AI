# language: pl
Funkcja: Timery
  Czytelnik uruchamia timer okresowy i timer, który kończy program.

  Scenariusz: Timer tyka, a drugi timer kończy pętlę spin
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby timers.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Tik 1"
    Oraz wyjście zawiera "Tik 4"
    Oraz wyjście pasuje do wzorca "Stop po \d+ tikach"
    Oraz wyjście zawiera "Szybki timer anulowany: true"
