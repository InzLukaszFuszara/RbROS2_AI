# language: pl
Funkcja: Czas symulowany
  Czytelnik steruje czasem węzła z tematu /clock, jak w symulatorze.

  Scenariusz: Węzeł z use_sim_time podąża za przyspieszonym zegarem
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby sim_clock.rb"
    Wtedy "ruby sim_clock.rb" wypisze "Publikuję /clock"
    Jeżeli wykonam "ruby sim_aware.rb --ros-args -p use_sim_time:=true"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Czas symulowany aktywny: true"
    Oraz wyjście pasuje do wzorca "Czas ROS: 10[0-3]\d\.\d s"
    Oraz wyjście pasuje do wzorca "Skok czasu o -[23]\d\.\d s"
    Oraz wyjście zawiera "Tyknięć na sekundę rzeczywistą: więcej niż 3"

  Scenariusz: Bez use_sim_time węzeł używa czasu systemowego
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby sim_aware.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Czas symulowany aktywny: false"
    Oraz wyjście zawiera "Tyknięć na sekundę rzeczywistą: mniej niż 3"
