# language: pl
Funkcja: Serwer usługi
  Czytelnik udostępnia usługę AddTwoInts i wywołuje ją narzędziem ros2.

  Scenariusz: ros2 service call dostaje sumę
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby add_two_ints_server.rb"
    Wtedy "ruby add_two_ints_server.rb" wypisze "Usługa gotowa: /add_two_ints"
    Jeżeli wykonam "ros2 service call /add_two_ints example_interfaces/srv/AddTwoInts '{a: 2, b: 40}'"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "sum=42"
    Oraz "ruby add_two_ints_server.rb" wypisze "Żądanie: a=2 b=40, suma=42"
