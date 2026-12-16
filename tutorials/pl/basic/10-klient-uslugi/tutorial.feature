# language: pl
Funkcja: Klient usługi
  Czytelnik wywołuje usługę z własnego programu i czeka na odpowiedź.

  Scenariusz: Klient czeka na serwer i dostaje sumę
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby add_two_ints_client.rb 20 22"
    Wtedy "ruby add_two_ints_client.rb 20 22" wypisze "Usługa niedostępna, czekam dalej..."
    Jeżeli uruchomię w tle "ruby add_two_ints_server.rb"
    Wtedy "ruby add_two_ints_client.rb 20 22" kończy się sukcesem
    Oraz "ruby add_two_ints_client.rb 20 22" wypisze "20 + 22 = 42"
