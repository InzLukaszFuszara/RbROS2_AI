# language: pl
Funkcja: Odroczona odpowiedź usługi
  Czytelnik odpowiada na żądania usługi później, z innego callbacku.

  Scenariusz: Odpowiedź przychodzi po odczekaniu na timer
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby slow_service.rb"
    Wtedy "ruby slow_service.rb" wypisze "Wolny serwer gotowy"
    Jeżeli wykonam "ros2 service call /slow_add example_interfaces/srv/AddTwoInts '{a: 7, b: 8}'"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "sum=15"
    Oraz "ruby slow_service.rb" wypisze "Przyjęto żądanie 1: 7 + 8"
    Oraz "ruby slow_service.rb" wypisze "Odpowiedziano na żądanie 1"
