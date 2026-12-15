# Budowanie i instalacja na Windowsie

> **Status: eksperymentalny.** Procedurę sprawdza workflow
> `.github/workflows/windows.yml` (GitHub Actions, `windows-2022`). Zgłoszenia
> problemów są mile widziane.

Platforma docelowa: **Windows 10/11 x64** i **ROS 2 Jazzy**.

## Ważne: binaria ROS 2 dla Windowsa są za stare

Od wersji 1.1 gem wymaga `rclcpp_action` w wersji co najmniej **28.1.18**
(`rclcpp_action::GenericClient`, marzec 2026). Ostatnie binaria Jazzy dla
Windowsa (`ros2-jazzy-20260128-windows-release-amd64.zip`, Patch Release 7)
zawierają `rclcpp_action` **28.1.16**, a nowsze wydania Jazzy nie mają już
binariów dla Windowsa. Dlatego ROS 2 Jazzy trzeba **zbudować ze źródeł**
(krok 2). Z binariami budowa gema kończy się komunikatem
`rclcpp_action >= 28.1.18 required`.

## Ważne: kompilator musi być ten sam (MSVC)

ROS 2 na Windowsie budowany jest kompilatorem **MSVC** (Visual Studio).
`rclcpp` to biblioteka C++, a ABI C++ kompilatorów MSVC i MinGW są
niezgodne. Dlatego:

- **nie** używaj RubyInstaller (Ruby+Devkit, MSYS2/MinGW),
- użyj Ruby zbudowanego przez MSVC (**mswin**), np. paczki `ruby-mswin`
  z <https://github.com/MSP-Greg/ruby-loco/releases> albo Ruby zbudowanego
  samodzielnie ze źródeł (`win32\configure.bat` + `nmake`).

Sprawdzenie: `ruby -e "puts RUBY_PLATFORM"` musi zwrócić `x64-mswin64_140`.

## 1. Narzędzia

1. **Visual Studio 2019** (zalecane przez instrukcję ROS 2) **lub 2022**
   z obciążeniem *Desktop development with C++* albo *Build Tools* z MSVC
   i Windows SDK. ROS 2 i gem buduj tą samą wersją.
2. **Git for Windows**.
3. **pixi** (<https://pixi.sh/latest/>): menedżer zależności ROS 2
   (conda-forge). Po instalacji otwórz nowe okno PowerShell.
4. Długie ścieżki (PowerShell jako administrator):

   ```powershell
   New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name "LongPathsEnabled" -Value 1 -PropertyType DWORD -Force
   ```

## 2. ROS 2 Jazzy ze źródeł

Skrót oficjalnej instrukcji
<https://docs.ros.org/en/jazzy/Installation/Alternatives/Windows-Development-Setup.html>
(w razie różnic obowiązuje ona). Zależności (PowerShell):

```powershell
md C:\dev
cd C:\dev
irm https://raw.githubusercontent.com/ros2/ros2/refs/heads/jazzy/pixi.toml -OutFile pixi.toml
pixi install
```

Budowa — w **x64 Native Tools Command Prompt for VS** (menu Start):

```bat
cd /d C:\dev
pixi shell
md C:\dev\jazzy\src
cd /d C:\dev\jazzy
vcs import --input https://raw.githubusercontent.com/ros2/ros2/jazzy/ros2.repos src
colcon build --merge-install --packages-up-to rclcpp rclcpp_action rclcpp_lifecycle rclcpp_components rmw_fastrtps_cpp std_msgs example_interfaces composition --cmake-args -DBUILD_TESTING=OFF
```

`--packages-up-to` ogranicza budowę do pakietów potrzebnych gemowi, jego
testom i przykładom (kilka razy krócej niż pełne `colcon build --merge-install`,
które też działa). Wynik trafia do `C:\dev\jazzy\install`, domyślnej ścieżki
w `extconf.rb`.

## 3. Ruby mswin

Rozpakuj `ruby-mswin` np. do `C:\ruby-mswin` i dodaj `C:\ruby-mswin\bin`
do `PATH`. Następnie:

```bat
gem install bundler
```

## 4. Środowisko

Wszystkie polecenia wykonuj w **x64 Native Tools Command Prompt for VS**,
po załadowaniu środowiska pixi i ROS 2:

```bat
cd /d C:\dev
pixi shell
call C:\dev\jazzy\install\local_setup.bat
```

`pixi shell` udostępnia zależności ROS 2 (DLL, Python dla `local_setup.bat`),
a `local_setup.bat` ustawia `AMENT_PREFIX_PATH` (z niego `extconf.rb` bierze
katalogi `include\*` i `lib`) oraz dodaje katalogi z DLL ROS 2 do `PATH`.
Oba kroki są wymagane także w czasie działania programów Ruby (wtedy
wystarczy zwykły wiersz poleceń, bez MSVC).

## 5. Budowanie ze źródeł (rozwój)

```bat
git clone https://github.com/InzLukaszFuszara/RbROS2_AI.git
cd RbROS2_AI
bundle install
```

```bat
bundle exec rake compile
bundle exec rake test
bundle exec rake rubocop
bundle exec rake rdoc
```

`extconf.rb` wykrywa MSVC i ustawia `/std:c++17 /EHsc /DNOMINMAX`.

## 6. Instalacja gema

Z RubyGems:

```bat
gem install rbros2
```

Albo z lokalnego źródła (numer wersji z komunikatu `gem build`):

```bat
gem build rbros2.gemspec
gem install rbros2-1.3.1.gem
```

Kompilacja odbywa się przy instalacji, więc wykonuj ją w tym samym
wierszu poleceń (krok 4).

## 7. Sprawdzenie

```bat
ruby -e "require 'rbros2'; RbROS2.init; n = RbROS2::Node.new('hello'); n.logger.info('ok'); RbROS2.shutdown"
```

## Problemy

| Objaw | Rozwiązanie |
| --- | --- |
| `rclcpp_action >= 28.1.18 required` | ROS 2 z binariów (za stary) — zbuduj ze źródeł (krok 2) |
| `missing ROS 2 library: rclcpp` | nie wykonano `call C:\dev\jazzy\install\local_setup.bat` lub inna ścieżka instalacji ROS 2 |
| `cl` nie jest rozpoznawane | użyj *x64 Native Tools Command Prompt for VS* |
| `LoadError: The specified module could not be found` | brak DLL w `PATH` — wykonaj `pixi shell` i `local_setup.bat` przed uruchomieniem Ruby |
| błędy linkera z symbolami `std::` / `__cxx11` | Ruby jest z MinGW (RubyInstaller) — użyj Ruby mswin |
