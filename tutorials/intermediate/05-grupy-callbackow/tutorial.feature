# language: pl
Funkcja: Grupy callbacków i executor wielowątkowy
  Czytelnik wywołuje usługę synchronicznie z callbacku timera bez zakleszczenia.

  Scenariusz: Trzy synchroniczne wywołania usługi z timera
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby add_two_ints_server.rb"
    Oraz wykonam "ruby sync_call_in_callback.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście pasuje do wzorca "Wątków executora: \d+, usługa: /add_two_ints"
    Oraz wyjście zawiera "Wywołanie 1: ready -> 11"
    Oraz wyjście zawiera "Wywołanie 2: ready -> 12"
    Oraz wyjście zawiera "Wywołanie 3: ready -> 13"

  Scenariusz: Klient w grupie timera nie dostaje odpowiedzi na czas
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby add_two_ints_server.rb"
    Oraz wykonam "ruby sync_call_in_callback.rb one-group"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Wywołanie 1: timeout -> -"
    Oraz wyjście nie zawiera "ready"
