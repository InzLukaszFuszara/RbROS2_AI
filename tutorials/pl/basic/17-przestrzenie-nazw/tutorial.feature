# language: pl
Funkcja: Przestrzenie nazw
  Czytelnik sprawdza, jak węzeł rozwija nazwy względne, absolutne, prywatne i podwęzłów.

  Scenariusz: Rozwijanie nazw tematów w przestrzeni /robot1
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby names.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "status       -> /robot1/status"
    Oraz wyjście zawiera "/diagnostics -> /diagnostics"
    Oraz wyjście zawiera "~/debug      -> /robot1/arm_controller/debug"
    Oraz wyjście zawiera "Podwęzeł:  gripper -> /robot1/gripper/state"
    Oraz wyjście zawiera "Rozwinięcie nazwy usługi: /robot1/reset"

  Scenariusz: Ta sama aplikacja przeniesiona do innej przestrzeni nazw
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby names.rb --ros-args -r __ns:=/robot2"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "status       -> /robot2/status"
