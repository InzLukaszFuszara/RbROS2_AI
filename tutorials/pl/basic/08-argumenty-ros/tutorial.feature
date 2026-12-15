# language: pl
Funkcja: Argumenty ROS i remapowanie
  Czytelnik zmienia nazwę węzła, przestrzeń nazw i temat argumentami --ros-args.

  Scenariusz: Bez argumentów ROS
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby remapped_talker.rb 2"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Węzeł /talker publikuje na /chatter"
    Oraz wyjście zawiera "Wysłano 2 wiadomości"

  Scenariusz: Remapowanie nazwy węzła, przestrzeni nazw i tematu
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby remapped_talker.rb 4 --ros-args -r __node:=gadula -r __ns:=/robot -r chatter:=rozmowa"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Węzeł /robot/gadula publikuje na /robot/rozmowa"
    Oraz wyjście zawiera "Wysłano 4 wiadomości"
