# language: pl
Funkcja: Zbiór oczekiwania (WaitSet)
  Czytelnik sam czeka na wiadomości i warunek strażnika, bez executora.

  Scenariusz: Pętla obsługuje wiadomości, timeout i alarm
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby wait_set_loop.rb"
    Wtedy "ruby wait_set_loop.rb" wypisze "Czekam na zdarzenia"
    Jeżeli uruchomię w tle "ros2 topic pub --rate 2 /commands std_msgs/msg/String '{data: naprzód}'"
    Wtedy "ruby wait_set_loop.rb" kończy się sukcesem
    Oraz "ruby wait_set_loop.rb" wypisze "Polecenie: naprzód"
    Oraz "ruby wait_set_loop.rb" wypisze "Alarm z innego wątku!"
    Oraz "ruby wait_set_loop.rb" wypisze "Odebrane polecenia: naprzód"
