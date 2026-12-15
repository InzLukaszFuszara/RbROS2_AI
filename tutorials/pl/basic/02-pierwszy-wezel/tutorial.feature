# language: pl
Funkcja: Pierwszy węzeł
  Czytelnik tworzy węzeł w przestrzeni nazw i odczytuje jego nazwy.

  Scenariusz: Węzeł przedstawia się i loguje komunikat
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby my_node.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Nazwa: my_node"
    Oraz wyjście zawiera "Przestrzeń nazw: /demo"
    Oraz wyjście zawiera "Pełna nazwa: /demo/my_node"
    Oraz wyjście zawiera "[INFO]"
    Oraz wyjście zawiera "[demo.my_node]: Węzeł gotowy"
