# language: pl
Funkcja: Węzeł zarządzany (lifecycle)
  Czytelnik przeprowadza węzeł przez stany cyklu życia narzędziem ros2 lifecycle.

  Scenariusz: Konfiguracja, aktywacja, dezaktywacja i sprzątanie
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby managed_camera.rb"
    Wtedy "ruby managed_camera.rb" wypisze "Stan początkowy: unconfigured"
    Wtedy w ciągu 20 s polecenie "ros2 lifecycle get /camera" wypisze "unconfigured [1]"
    Jeżeli wykonam "ros2 lifecycle set /camera configure"
    Wtedy wyjście zawiera "Transitioning successful"
    Oraz "ruby managed_camera.rb" wypisze "Skonfigurowano kamerę"
    Jeżeli wykonam "ros2 lifecycle set /camera activate"
    Wtedy wyjście zawiera "Transitioning successful"
    Jeżeli wykonam "ros2 topic echo --once /frames std_msgs/msg/String"
    Wtedy wyjście pasuje do wzorca "data: klatka \d+"
    Jeżeli wykonam "ros2 lifecycle set /camera deactivate"
    Wtedy "ruby managed_camera.rb" wypisze "Kamera wstrzymana"
    Jeżeli wykonam "ros2 lifecycle set /camera cleanup"
    Wtedy "ruby managed_camera.rb" wypisze "Zasoby zwolnione"
    Jeżeli wykonam "ros2 lifecycle get /camera"
    Wtedy wyjście zawiera "unconfigured [1]"
