# language: pl
Funkcja: Poprawne zamykanie programu
  Czytelnik kończy pętlę spin z kodu i klawiszami Ctrl-C, sprzątając zasoby.

  Scenariusz: Program sam zamyka ROS 2 po trzech krokach
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby graceful.rb 3"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Pracuję... (3)"
    Oraz wyjście nie zawiera "Pracuję... (4)"
    Oraz wyjście zawiera "Callback zamykania: kontekst zamknięty"
    Oraz wyjście zawiera "Sprzątam: anuluję timer"
    Oraz wyjście zawiera "Koniec, ok? = false"

  @ctrl_c
  Scenariusz: Ctrl-C przerywa pętlę, a blok ensure sprząta
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby graceful.rb"
    Wtedy "ruby graceful.rb" wypisze "Pracuję... (2)"
    Jeżeli naciśnę Ctrl-C w "ruby graceful.rb"
    Wtedy "ruby graceful.rb" kończy się sukcesem
    Oraz "ruby graceful.rb" wypisze "Otrzymano Ctrl-C"
    Oraz "ruby graceful.rb" wypisze "Callback zamykania: kontekst zamknięty"
    Oraz "ruby graceful.rb" wypisze "Sprzątam: anuluję timer"
    Oraz "ruby graceful.rb" wypisze "Koniec, ok? = false"
