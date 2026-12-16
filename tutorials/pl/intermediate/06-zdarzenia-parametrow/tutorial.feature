# language: pl
Funkcja: Zdarzenia parametrów
  Czytelnik obserwuje zmiany parametrów innego węzła przez ParameterEventHandler.

  Scenariusz: Obserwator widzi zmianę max_speed w innym węźle
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby speed_limiter.rb"
    Oraz uruchomię w tle "ruby param_watcher.rb"
    Wtedy "ruby speed_limiter.rb" wypisze "Gotowy do zmian parametrów"
    Oraz "ruby param_watcher.rb" wypisze "Obserwuję parametry"
    Wtedy w ciągu 30 s polecenie "ros2 param set /speed_limiter max_speed 3.0" wypisze "Set parameter successful"
    Oraz "ruby param_watcher.rb" wypisze "Węzeł /speed_limiter zmienił max_speed na 3.0"
    Oraz "ruby param_watcher.rb" wypisze "Zdarzenie z /speed_limiter: max_speed"
