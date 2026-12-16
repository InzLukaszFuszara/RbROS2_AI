# language: pl
Funkcja: Wydawca (talker)
  Czytelnik publikuje wiadomości na temacie chatter i odbiera je narzędziem ros2.

  @ctrl_c
  Scenariusz: ros2 topic echo odbiera wiadomość z talker.rb
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby talker.rb"
    Wtedy "ruby talker.rb" wypisze "Publikuję: 'Hello World: 1'"
    Jeżeli wykonam "ros2 topic echo --once /chatter std_msgs/msg/String"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście pasuje do wzorca "data: 'Hello World: \d+'"
    Jeżeli naciśnę Ctrl-C w "ruby talker.rb"
    Wtedy "ruby talker.rb" kończy się sukcesem
