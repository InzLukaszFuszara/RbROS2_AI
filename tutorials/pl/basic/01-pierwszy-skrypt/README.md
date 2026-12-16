---
title: Pierwszy skrypt
summary: Instalujesz gem, ładujesz go w Ruby i poznajesz cykl życia ROS 2 - init, ok?, shutdown.
---

## Przygotowanie

Gem `rbros2` kompiluje rozszerzenie natywne przeciwko `rclcpp`, dlatego
przed instalacją musisz mieć ROS 2 Jazzy i aktywne jego środowisko:

```bash
sudo apt install ros-jazzy-ros-base ros-jazzy-example-interfaces
source /opt/ros/jazzy/setup.bash
gem install rbros2
```

Polecenie `source /opt/ros/jazzy/setup.bash` wykonuj w każdym nowym
terminalu, w którym uruchamiasz programy ROS 2 (albo dopisz je do `~/.bashrc`).

## Kod

<!-- file: hello.rb -->

## Jak to działa

- `require 'rbros2'` ładuje gem; `RbROS2::VERSION` to jego wersja.
- `RbROS2.init` inicjalizuje bibliotekę kliencką ROS 2 (`rclcpp::init`).
  Każdy program ROS 2 zaczyna się od inicjalizacji.
- `RbROS2.ok?` mówi, czy kontekst ROS 2 jest aktywny. Pętle programów
  zwykle kręcą się, dopóki zwraca `true`.
- `RbROS2.shutdown` zamyka kontekst; potem `ok?` zwraca `false`.

## Uruchomienie

```bash
ruby hello.rb
```

Zobaczysz wersję gemu i stan kontekstu przed i po zamknięciu:

```text
rbros2 1.3.2
ROS 2 działa: true
Po shutdown: false
```

> Jeśli `require 'rbros2'` kończy się błędem, sprawdź, czy w tym terminalu
> wykonano `source /opt/ros/jazzy/setup.bash`.
