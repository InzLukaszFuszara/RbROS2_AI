# language: pl
Funkcja: Serwer akcji
  Czytelnik udostępnia akcję Fibonacci z informacją zwrotną i wywołuje ją narzędziem ros2.

  Scenariusz: ros2 action send_goal dostaje feedback i wynik
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby fibonacci_server.rb"
    Wtedy "ruby fibonacci_server.rb" wypisze "Serwer akcji gotowy"
    Jeżeli wykonam "ros2 action send_goal --feedback /fibonacci example_interfaces/action/Fibonacci '{order: 5}'"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Goal accepted"
    Oraz wyjście zawiera "Feedback:"
    Oraz wyjście zawiera "Goal finished with status: SUCCEEDED"
    Oraz wyjście pasuje do wzorca "sequence:\n- 0\n- 1\n- 1\n- 2\n- 3\n- 5"
    Oraz "ruby fibonacci_server.rb" wypisze "Cel osiągnięty: [0, 1, 1, 2, 3, 5]"

  Scenariusz: Serwer odrzuca niepoprawny cel
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby fibonacci_server.rb"
    Wtedy "ruby fibonacci_server.rb" wypisze "Serwer akcji gotowy"
    Jeżeli wykonam "ros2 action send_goal /fibonacci example_interfaces/action/Fibonacci '{order: 0}'"
    Wtedy wyjście zawiera "Goal was rejected."
