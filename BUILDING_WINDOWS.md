# Budowanie i instalacja na Windowsie

> **Status: eksperymentalny.** Konfiguracja nie jest jeszcze testowana w CI
> projektu. Zgłoszenia problemów są mile widziane.

Platforma docelowa: **Windows 10/11 x64** i **ROS 2 Jazzy** (instalacja binarna).

## Ważne: kompilator musi być ten sam (MSVC)

Binaria ROS 2 dla Windowsa są budowane kompilatorem **MSVC** (Visual Studio).
`rclcpp` to biblioteka C++, a ABI C++ kompilatorów MSVC i MinGW są
niezgodne. Dlatego:

- **nie** używaj RubyInstaller (Ruby+Devkit, MSYS2/MinGW),
- użyj Ruby zbudowanego przez MSVC (**mswin**), np. paczki `ruby-mswin`
  z <https://github.com/MSP-Greg/ruby-loco/releases> albo Ruby zbudowanego
  samodzielnie ze źródeł (`win32\configure.bat` + `nmake`).

Sprawdzenie: `ruby -e "puts RUBY_PLATFORM"` musi zwrócić `x64-mswin64_140`.

## 1. Narzędzia

1. **Visual Studio 2019 lub 2022** z obciążeniem *Desktop development with C++*
   (wersję wymaganą przez daną wersję ROS 2 podaje instrukcja z kroku 2).
2. **Git for Windows**.

## 2. Biblioteki ROS 2 (rclcpp)

Zainstaluj ROS 2 Jazzy (binarnie) zgodnie z oficjalną instrukcją:
<https://docs.ros.org/en/jazzy/Installation/Windows-Install-Binary.html>.
Instrukcja zakłada katalog `C:\dev\ros2_jazzy`, który jest też domyślną
ścieżką w `extconf.rb`.

Od wersji 1.1 gem wymaga `rclcpp_action` w wersji co najmniej 28.1.18
(`rclcpp_action::GenericClient`), czyli wydania Jazzy z 2026 roku lub nowszego;
starsza instalacja kończy budowę komunikatem `rclcpp_action >= 28.1.18 required`.

## 3. Ruby mswin

Rozpakuj `ruby-mswin` np. do `C:\ruby-mswin` i dodaj `C:\ruby-mswin\bin`
do `PATH`. Następnie:

```bat
gem install bundler
```

## 4. Środowisko

Wszystkie polecenia wykonuj w **x64 Native Tools Command Prompt for VS**
(dostępny w menu Start), po załadowaniu środowiska ROS 2:

```bat
call C:\dev\ros2_jazzy\local_setup.bat
```

Skrypt ustawia `AMENT_PREFIX_PATH` (z niego `extconf.rb` bierze katalogi
`include\*` i `lib`) oraz dodaje katalogi z DLL ROS 2 do `PATH`, co jest
wymagane także w czasie działania programów Ruby.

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

Albo z lokalnego źródła:

```bat
gem build rbros2.gemspec
gem install rbros2-1.0.0.gem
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
| `missing ROS 2 library: rclcpp` | nie wykonano `call C:\dev\ros2_jazzy\local_setup.bat` lub inna ścieżka instalacji ROS 2 |
| `cl` nie jest rozpoznawane | użyj *x64 Native Tools Command Prompt for VS* |
| `LoadError: The specified module could not be found` | brak DLL ROS 2 w `PATH` — załaduj `local_setup.bat` przed uruchomieniem Ruby |
| błędy linkera z symbolami `std::` / `__cxx11` | Ruby jest z MinGW (RubyInstaller) — użyj Ruby mswin |
