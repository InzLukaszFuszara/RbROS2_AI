# language: pl
Funkcja: Logowanie
  Czytelnik używa poziomów logowania, loggera potomnego i wariantów _once/_skipfirst.

  Scenariusz: Komunikaty pojawiają się zgodnie z poziomem i wariantem
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby logging.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście nie zawiera "Niewidoczny"
    Oraz wyjście zawiera "[INFO] "
    Oraz wyjście zawiera "[WARN] "
    Oraz wyjście zawiera "[ERROR] "
    Oraz wyjście zawiera "[DEBUG] "
    Oraz wyjście zawiera "Poziom efektywny: debug"
    Oraz wyjście zawiera "Logger potomny: logging_demo.motor"
    Oraz wyjście zawiera "Tylko raz (iteracja 0)"
    Oraz wyjście nie zawiera "Tylko raz (iteracja 1)"
    Oraz wyjście nie zawiera "Pomijam pierwszy (iteracja 0)"
    Oraz wyjście zawiera "Pomijam pierwszy (iteracja 2)"

  Scenariusz: Poziom logowania z wiersza poleceń
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby logging.rb --ros-args --log-level debug"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Niewidoczny: domyślny poziom to INFO"
