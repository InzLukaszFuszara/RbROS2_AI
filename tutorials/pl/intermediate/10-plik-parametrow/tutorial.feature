# language: pl
Funkcja: Plik parametrów YAML
  Czytelnik ładuje parametry węzła z pliku YAML.

  Scenariusz: Bez pliku obowiązują wartości domyślne
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby drive.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Koła: 2 x 0.05 m"
    Oraz wyjście zawiera "Prędkość: 0.5 m/s, nazwa: robot"

  Scenariusz: Plik YAML nadpisuje wartości
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby drive.rb --ros-args --params-file robot.yaml"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Koła: 4 x 0.08 m"
    Oraz wyjście zawiera "Prędkość: 1.5 m/s, nazwa: łazik"

  Scenariusz: Odczyt pliku YAML w kodzie
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby inspect_yaml.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "/drive: max_speed=1.5, name=łazik, wheels.count=4, wheels.radius=0.08"
