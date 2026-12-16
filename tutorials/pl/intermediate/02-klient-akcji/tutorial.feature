# language: pl
Funkcja: Klient akcji
  Czytelnik wysyła cel do serwera akcji i obsługuje odpowiedź, postęp i wynik callbackami.

  Scenariusz: Klient dostaje postęp i wynik
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby fibonacci_server.rb"
    Jeżeli wykonam "ruby fibonacci_client.rb 6"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Cel przyjęty"
    Oraz wyjście zawiera "Postęp: 8 (7 liczb)"
    Oraz wyjście zawiera "Wynik (succeeded): 0 1 1 2 3 5 8"

  Scenariusz: Klient dowiaduje się o odrzuceniu celu
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby fibonacci_server.rb"
    Jeżeli wykonam "ruby fibonacci_client.rb 99"
    Wtedy polecenie kończy się błędem
    Oraz wyjście zawiera "Cel odrzucony"
