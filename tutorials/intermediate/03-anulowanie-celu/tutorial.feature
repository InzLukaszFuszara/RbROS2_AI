# language: pl
Funkcja: Anulowanie celu akcji
  Czytelnik anuluje długi cel po kilku komunikatach postępu.

  Scenariusz: Cel zostaje anulowany przed końcem
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby fibonacci_server.rb"
    Jeżeli wykonam "ruby cancel_client.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Postęp 3: 3"
    Oraz wyjście zawiera "Prośba o anulowanie: 1 cel(e) w trakcie anulowania"
    Oraz wyjście pasuje do wzorca "Wynik \(canceled\): \d+ liczb"
    Oraz "ruby fibonacci_server.rb" wypisze "Cel anulowany"
