# language: pl
Funkcja: Zdarzenia QoS
  Czytelnik reaguje na przekroczenie terminu (deadline) i niezgodność profili QoS.

  Scenariusz: Termin jest przekraczany, a wydawca best effort jest niezgodny
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby qos_events.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Niezgodne QoS, polityka: reliability"
    Oraz wyjście zawiera "Puls: 1"
    Oraz wyjście zawiera "Przekroczony termin! łącznie: 1"
    Oraz wyjście zawiera "Wydawca nie dotrzymał terminu (1)"
