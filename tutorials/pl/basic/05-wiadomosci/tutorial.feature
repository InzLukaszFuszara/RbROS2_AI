# language: pl
Funkcja: Wiadomości
  Czytelnik ładuje typy wiadomości, tworzy je, porównuje i serializuje.

  Scenariusz: Operacje na wiadomościach geometry_msgs
    Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2
    Jeżeli wykonam "ruby messages.rb"
    Wtedy polecenie kończy się sukcesem
    Oraz wyjście zawiera "Domyślnie: 0.0"
    Oraz wyjście zawiera "Prędkość: 0.5 m/s, obrót: 1.2 rad/s"
    Oraz wyjście zawiera "Równe: true"
    Oraz wyjście zawiera "Hash: linear, angular -> x=0.5"
    Oraz wyjście zawiera "Wierzchołków: 3"
    Oraz wyjście zawiera "Pola Point: x, y, z"
    Oraz wyjście zawiera "CDR: 52 bajtów"
    Oraz wyjście zawiera "Po deserializacji równe: true"
