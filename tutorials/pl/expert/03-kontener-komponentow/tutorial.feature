# language: pl
Funkcja: Kontener komponentów
  Czytelnik ładuje do jednego procesu komponent C++ i komponent napisany w Ruby.

  Scenariusz: Talker z C++ i Echo z Ruby w jednym kontenerze
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby container.rb"
    Wtedy "ruby container.rb" wypisze "Kontener gotowy: /ComponentManager"
    Jeżeli wykonam "ros2 component load /ComponentManager ruby_tutorial ruby_tutorial::Echo"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Loaded component 1 into '/ComponentManager' container node as '/echo'"
    Jeżeli wykonam "ros2 component load /ComponentManager composition composition::Talker"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "as '/talker'"
    Oraz "ruby container.rb" wypisze "Echo: Hello World: 1"
    Jeżeli wykonam "ros2 topic echo --once /echo std_msgs/msg/String"
    Wtedy wyjście pasuje do wzorca "data: 'HELLO WORLD: \d+'"
    Jeżeli wykonam "ros2 component list"
    Wtedy wyjście zawiera "1  /echo"
    Oraz wyjście zawiera "2  /talker"
    Jeżeli wykonam "ros2 component unload /ComponentManager 2"
    Wtedy wyjście zawiera "Unloaded component 2"
