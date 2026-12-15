# language: pl
Funkcja: Czas i zegar
  Czytelnik używa Duration, Time i Clock węzła.

  Scenariusz: Arytmetyka czasu i usypianie na zegarze
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby time.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Pół sekundy: 0.5 s = 500000000 ns"
    Oraz wyjście zawiera "Suma: 1.0 s, iloczyn: 1.5 s"
    Oraz wyjście zawiera "Porównanie: true"
    Oraz wyjście zawiera "Zegar węzła: ros_time"
    Oraz wyjście zawiera "Minęło co najmniej 0.5 s: true"
    Oraz wyjście zawiera "sec=true, nanosec<1e9: true"
    Oraz wyjście zawiera "Zegar monotoniczny: steady_time"
