# language: pl
Funkcja: Własna pętla z spin_some i spin_once
  Czytelnik obsługuje callbacki we własnej pętli programu zamiast blokującego spin.

  Scenariusz: Suma liczb rośnie krok po kroku
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby manual_loop.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Krok 1: suma = 1"
    Oraz wyjście zawiera "Krok 5: suma = 15"
    Oraz wyjście zawiera "Po spin_once: suma = 115 (/numbers)"
