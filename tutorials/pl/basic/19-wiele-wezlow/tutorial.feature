# language: pl
Funkcja: Wiele węzłów w jednym procesie
  Czytelnik dodaje dwa węzły do jednego executora.

  Scenariusz: Monitor odbiera pomiary czujnika w tym samym procesie
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby two_nodes.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "[monitor]: Temperatura: 21.5 °C"
    Oraz wyjście zawiera "[monitor]: Temperatura: 23.5 °C"
    Oraz wyjście zawiera "Średnia: 22.33 °C z /temperature"

