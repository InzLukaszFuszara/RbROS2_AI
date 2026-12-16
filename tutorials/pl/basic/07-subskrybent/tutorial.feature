# language: pl
Funkcja: Subskrybent (listener)
  Czytelnik odbiera wiadomości wysyłane przez ros2 topic pub.

  Scenariusz: listener.rb odbiera trzy wiadomości i kończy działanie
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby listener.rb"
    Wtedy "ruby listener.rb" wypisze "Słucham na /chatter"
    Jeżeli uruchomię w tle "ros2 topic pub --rate 5 /chatter std_msgs/msg/String '{data: Cześć}'"
    Wtedy "ruby listener.rb" wypisze "Usłyszałem: [Cześć]"
    Oraz "ruby listener.rb" kończy się sukcesem
    Oraz "ruby listener.rb" wypisze "Odebrano 3 wiadomości"
