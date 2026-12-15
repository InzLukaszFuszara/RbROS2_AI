# language: pl
Funkcja: Parametry
  Czytelnik deklaruje parametry z wartościami domyślnymi i nadpisuje je z wiersza poleceń.

  Scenariusz: Wartości domyślne
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby greeter.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Witaj, świecie."
    Oraz wyjście zawiera "Czy jest 'name': true, czy jest 'speed': false"
    Oraz wyjście zawiera "Opis 'name': Kogo pozdrawiamy"

  Scenariusz: Wartości z wiersza poleceń
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby greeter.rb --ros-args -p name:=Ruby -p repeat:=3 -p excited:=true"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście pasuje do wzorca "(Witaj, Ruby!.*\n.*){3}"
    Oraz wyjście nie zawiera "świecie"
