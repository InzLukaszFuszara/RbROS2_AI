# language: pl
Funkcja: Parametry innego węzła
  Czytelnik odczytuje, zmienia i listuje parametry zdalnego węzła klientem SyncParametersClient.

  Scenariusz: Konfigurator zmienia promień koła robota
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby robot_config.rb"
    Wtedy "ruby robot_config.rb" wypisze "Konfiguracja robota gotowa"
    Jeżeli wykonam "ruby configurator.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "robot_name = \"r2\" (string)"
    Oraz wyjście zawiera "wheel_radius = 0.05 (double)"
    Oraz wyjście zawiera "sensors = [\"lidar\", \"camera\"] (string_array)"
    Oraz wyjście zawiera "Zmiany udane: [true, true]"
    Oraz wyjście zawiera "Parametry zdalnego węzła: robot_name, sensors, start_type_description_service, use_sim_time, wheel_radius"
    Oraz wyjście zawiera "Nowy promień: 0.07"
    Jeżeli wykonam "ros2 param get /robot_config robot_name"
    Wtedy wyjście zawiera "String value is: r3"
