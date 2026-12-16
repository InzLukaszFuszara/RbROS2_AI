# language: pl
Funkcja: Wiadomości generyczne i serializowane
  Czytelnik przekazuje wiadomości dowolnego typu bez ich deserializacji.

  Scenariusz: Przekaźnik przesyła wiadomości z /in na /out
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby topic_relay.rb /in /out geometry_msgs/msg/Point"
    Wtedy "ruby topic_relay.rb /in /out geometry_msgs/msg/Point" wypisze "Przekaźnik /in -> /out (geometry_msgs/msg/Point)"
    Jeżeli uruchomię w tle "ros2 topic pub --rate 5 /in geometry_msgs/msg/Point '{x: 1.5, y: 2.0}'"
    Wtedy "ruby topic_relay.rb /in /out geometry_msgs/msg/Point" wypisze "Przekazano 28 bajtów (1)"
    Jeżeli wykonam "ros2 topic echo --once /out geometry_msgs/msg/Point"
    Wtedy wyjście zawiera "x: 1.5"
    Oraz wyjście zawiera "y: 2.0"
    Oraz "ruby topic_relay.rb /in /out geometry_msgs/msg/Point" wypisze "Podgląd: #<geometry_msgs/msg/Point x=1.5, y=2.0, z=0.0>"
