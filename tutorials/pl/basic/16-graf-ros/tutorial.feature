# language: pl
Funkcja: Graf ROS
  Czytelnik odczytuje węzły, tematy i ich uczestników z grafu ROS.

  Scenariusz: Węzeł widzi subskrybenta uruchomionego przez ros2 topic echo
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli uruchomię w tle "ruby graph_explorer.rb"
    Wtedy "ruby graph_explorer.rb" wypisze "Czekam na subskrybenta /status..."
    Jeżeli uruchomię w tle "ros2 topic echo /status std_msgs/msg/String"
    Wtedy "ruby graph_explorer.rb" kończy się sukcesem
    Oraz "ruby graph_explorer.rb" wypisze "Wydawców /status: 1, subskrybentów: 1"
    Oraz "ruby graph_explorer.rb" wypisze "/graph_explorer"
    Oraz "ruby graph_explorer.rb" wypisze "Typ /status: std_msgs/msg/String"
    Oraz "ruby graph_explorer.rb" wypisze wzorzec "Subskrybent: /\w+ \((reliable|best_effort)\)"
