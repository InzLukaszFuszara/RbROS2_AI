# Budowanie i instalacja na Linuksie

Instrukcja dla **Ubuntu 24.04 (Noble)** i **ROS 2 Jazzy** — konfiguracja
referencyjna projektu, na której uruchamiane są testy. Inne dystrybucje:
zainstaluj ROS 2 Jazzy zgodnie z <https://docs.ros.org/en/jazzy/Installation.html>,
a dalej postępuj od kroku 3. Bazzite (i inne systemy Fedora Atomic):
sekcja [Bazzite](#bazzite).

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
sudo apt-get install -y ros-jazzy-rclcpp ros-jazzy-rclcpp-action ros-jazzy-rclcpp-lifecycle ros-jazzy-rclcpp-components ros-jazzy-rmw-fastrtps-cpp ros-jazzy-std-msgs
```

Do uruchamiania testów (`rake test`, krok 4) i przykładów potrzebne są
jeszcze interfejsy przykładowe i komponenty C++ z pakietu `composition`:

```bash
sudo apt-get install -y ros-jazzy-example-interfaces ros-jazzy-composition
```

Pełna instalacja (`ros-jazzy-ros-base` lub `ros-jazzy-desktop`) też działa.
Klienci akcji używają `rclcpp_action::GenericClient` z `rclcpp_action`
28.1.18 lub nowszego; przy starszej instalacji gem kompiluje dołączoną kopię
`GenericClient` (zalecana jest jednak aktualizacja: `sudo apt-get upgrade`).
Od wersji 1.2 gem linkuje też `rclcpp_lifecycle`, a od 1.3 `rclcpp_components`
(biblioteka `component_manager`); oba są częścią `ros-jazzy-ros-base`.

## 2. Ruby ≥ 3.1 z nagłówkami

```bash
sudo apt-get install -y ruby-full
```

Systemowy Ruby instaluje gemy do `/var/lib/gems`, do którego zwykły
użytkownik nie ma prawa zapisu (`gem install` kończy się błędem
`Gem::FilePermissionError`), a pakiet `ruby-full` nie zawiera polecenia
`bundle`. Ustaw więc katalog gemów w katalogu domowym (jednorazowo):

```bash
echo 'export GEM_HOME="$HOME/.gem"' >> ~/.bashrc
echo 'export PATH="$GEM_HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

Ruby z rbenv/asdf/rvm również jest obsługiwany (nagłówki instalują się razem
z interpreterem, a gemy trafiają do katalogu domowego, więc powyższy krok
jest zbędny). Sprawdzenie: `ruby -v`. Gem jest testowany (workflow
`.github/workflows/linux.yml`) na Ruby 3.2, 3.4 i 4.0.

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

`bundle exec rake` uruchamia rubocop, kompilację i testy. Kompilacja trwa
kilka minut; `MAKEFLAGS=-j$(nproc) bundle exec rake compile` używa wszystkich
rdzeni. Testy wymagają pakietów `ros-jazzy-example-interfaces` i
`ros-jazzy-composition` (krok 1).

## 5. Instalacja gema

Z RubyGems (po opublikowaniu gema):

```bash
gem install rbros2
```

Albo z lokalnego źródła:

```bash
gem build rbros2.gemspec
gem install ./rbros2-*.gem
```

Podczas `gem install` rozszerzenie jest kompilowane (kilka minut), więc
środowisko ROS 2 musi być aktywne (krok 3). Instalacja w projekcie przez Bundler:

```ruby
# Gemfile
gem 'rbros2', '~> 1.0'
```

## 6. Sprawdzenie

```bash
ruby -e 'require "rbros2"; RbROS2.init; n = RbROS2::Node.new("hello"); n.logger.info("ok"); RbROS2.shutdown'
```

## Bazzite

Bazzite to niemodyfikowalny system oparty na Fedora Atomic, a ROS 2 Jazzy ma
pakiety binarne tylko dla Ubuntu 24.04. Zamiast instalować ROS w systemie,
uruchom Ubuntu 24.04 w kontenerze [Distrobox](https://docs.bazzite.gg/Installing_and_Managing_Software/Distrobox/)
(preinstalowany w Bazzite) i wykonaj w nim kroki 1–6 z tej instrukcji.

```bash
distrobox create --name ros-jazzy --image docker.io/library/ubuntu:24.04 --home ~/distrobox/ros-jazzy
distrobox enter ros-jazzy
```

`--home` daje kontenerowi osobny katalog domowy, dzięki czemu gemy i
konfiguracja Ruby z kontenera nie mieszają się z systemem gospodarza
(opcja nieobowiązkowa; bez niej kontener używa `~` gospodarza).
Repozytorium sklonuj wtedy wewnątrz `~/distrobox/ros-jazzy`.

Po wejściu do kontenera (znak zachęty `ros-jazzy`) wykonaj kroki 1–6
(`sudo` działa w kontenerze bez zmian w systemie gospodarza). Każda nowa
sesja zaczyna się od:

```bash
distrobox enter ros-jazzy
source /opt/ros/jazzy/setup.bash
```

Kontener korzysta z sieci gospodarza, więc węzły ROS 2 w nim widzą inne
węzły w sieci lokalnej (DDS) bez dodatkowej konfiguracji. Kontener można
też utworzyć graficznie (Kontainer w KDE, DistroShelf w GNOME).

## Problemy

| Objaw | Rozwiązanie |
| --- | --- |
| `missing ROS 2 library: rclcpp` | nie wykonano `source /opt/ros/jazzy/setup.bash` |
| `mkmf.rb can't find header files for ruby` | zainstaluj `ruby-dev` / `ruby-full` |
| `Gem::FilePermissionError` (`/var/lib/gems`) albo `bundle: command not found` | ustaw `GEM_HOME` (krok 2) i wykonaj `gem install bundler` |
| `package 'example_interfaces' not found` w testach | zainstaluj `ros-jazzy-example-interfaces ros-jazzy-composition` (krok 1) |
| `rmw implementation not found` przy `RbROS2.init` | zainstaluj `ros-jazzy-rmw-fastrtps-cpp` lub ustaw `RMW_IMPLEMENTATION` |
| Bazzite: `apt-get: command not found` | polecenia wykonujesz na gospodarzu — najpierw `distrobox enter ros-jazzy` |
| po aktualizacji ROS błąd ładowania `rbros2.so` | przebuduj: `bundle exec rake clobber compile` lub `gem pristine rbros2` |
