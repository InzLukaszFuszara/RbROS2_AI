# language: pl
Funkcja: Jakość usług (QoS)
  Czytelnik używa trwałości transient_local, by spóźniony subskrybent dostał ostatnią wiadomość.

  Scenariusz: Spóźniony subskrybent dostaje wiadomość opublikowaną wcześniej
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby map_publisher.rb"
    Wtedy "ruby map_publisher.rb" wypisze "Opublikowano raz; trwałość: transient_local, niezawodność: reliable, głębokość: 1"
    Jeżeli wykonam "ruby late_subscriber.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Mapa: piętro 1"
    Jeżeli wykonam "ros2 topic echo --once --qos-durability transient_local --qos-reliability reliable /map_name std_msgs/msg/String"
    Wtedy wyjście zawiera "data: piętro 1"
