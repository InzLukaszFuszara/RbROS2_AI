# language: pl
Funkcja: Nagłówki, znaczniki czasu i tablice
  Czytelnik publikuje sensor_msgs/LaserScan z nagłówkiem i przetwarza tablicę pomiarów.

  Scenariusz: Subskrybent znajduje najbliższą przeszkodę
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby scan_publisher.rb"
    Wtedy "ruby scan_publisher.rb" wypisze "Publikuję /scan"
    Jeżeli wykonam "ruby nearest_obstacle.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Ramka laser, 5 pomiarów, najbliżej 1.0 m pod kątem -90°, wiek OK"
