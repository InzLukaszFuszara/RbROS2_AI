# Budowanie i instalacja na Linuksie

Instrukcja dla **Ubuntu 24.04 (Noble)** i **ROS 2 Jazzy** — konfiguracja
referencyjna projektu, na której uruchamiane są testy. Inne dystrybucje:
zainstaluj ROS 2 Jazzy zgodnie z <https://docs.ros.org/en/jazzy/Installation.html>,
a dalej postępuj od kroku 3.

## 1. Biblioteki ROS 2 (rclcpp)

```bash
sudo apt-get update
sudo apt-get install -y curl gnupg lsb-release build-essential
```

```bash
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg
```

```bash
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/ros2.list
```

```bash
sudo apt-get update
sudo apt-get install -y ros-jazzy-rclcpp ros-jazzy-rmw-fastrtps-cpp ros-jazzy-std-msgs
```

Pełna instalacja (`ros-jazzy-ros-base` lub `ros-jazzy-desktop`) też działa.

## 2. Ruby ≥ 3.1 z nagłówkami

```bash
sudo apt-get install -y ruby-full
```

Ruby z rbenv/asdf/rvm również jest obsługiwany (nagłówki instalują się razem
z interpreterem). Sprawdzenie: `ruby -v`.

## 3. Środowisko ROS 2

W każdej nowej powłoce, przed budowaniem i uruchamianiem programów:

```bash
source /opt/ros/jazzy/setup.bash
```

`extconf.rb` wyszukuje nagłówki i biblioteki w katalogach z
`AMENT_PREFIX_PATH` (domyślnie `/opt/ros/jazzy`) i zapisuje `rpath`,
więc `LD_LIBRARY_PATH` nie jest wymagany do załadowania rozszerzenia.
Zmienne ROS (np. `RMW_IMPLEMENTATION`, `ROS_DOMAIN_ID`) nadal pochodzą
z `setup.bash`.

## 4. Budowanie ze źródeł (rozwój)

```bash
git clone https://github.com/InzLukaszFuszara/RbROS2_AI.git
cd RbROS2_AI
gem install bundler
bundle install
```

```bash
bundle exec rake compile   # rozszerzenie natywne -> lib/rbros2/rbros2.so
bundle exec rake test      # testy jednostkowe
bundle exec rake rubocop   # lint
bundle exec rake rdoc      # dokumentacja w doc/
```

`bundle exec rake` uruchamia rubocop, kompilację i testy.

## 5. Instalacja gema

Z RubyGems:

```bash
gem install rbros2
```

Albo z lokalnego źródła:

```bash
gem build rbros2.gemspec
gem install ./rbros2-1.0.0.gem
```

Podczas `gem install` rozszerzenie jest kompilowane, więc środowisko ROS 2
musi być aktywne (krok 3). Instalacja w projekcie przez Bundler:

```ruby
# Gemfile
gem 'rbros2', '~> 1.0'
```

## 6. Sprawdzenie

```bash
ruby -e 'require "rbros2"; RbROS2.init; n = RbROS2::Node.new("hello"); n.logger.info("ok"); RbROS2.shutdown'
```

## Problemy

| Objaw | Rozwiązanie |
| --- | --- |
| `missing ROS 2 library: rclcpp` | nie wykonano `source /opt/ros/jazzy/setup.bash` |
| `mkmf.rb can't find header files for ruby` | zainstaluj `ruby-dev` / `ruby-full` |
| `rmw implementation not found` przy `RbROS2.init` | zainstaluj `ros-jazzy-rmw-fastrtps-cpp` lub ustaw `RMW_IMPLEMENTATION` |
| po aktualizacji ROS błąd ładowania `rbros2.so` | przebuduj: `bundle exec rake clobber compile` lub `gem pristine rbros2` |
