# language: pl
Funkcja: Zmiana parametrów w locie
  Czytelnik waliduje zmiany parametrów i reaguje na zaakceptowane zmiany.

  Scenariusz: Poprawna wartość jest przyjęta, błędna odrzucona
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby speed_limiter.rb"
    Wtedy "ruby speed_limiter.rb" wypisze "Gotowy do zmian parametrów"
    Jeżeli wykonam "ros2 param set /speed_limiter max_speed 2.5"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Set parameter successful"
    Oraz "ruby speed_limiter.rb" wypisze "Nowa wartość max_speed = 2.5"
    Jeżeli wykonam "ros2 param set /speed_limiter max_speed 9.0"
    Wtedy wyjście zawiera "max_speed musi być w zakresie 0..5"
    Jeżeli wykonam "ros2 param get /speed_limiter max_speed"
    Wtedy wyjście zawiera "Double value is: 2.5"
