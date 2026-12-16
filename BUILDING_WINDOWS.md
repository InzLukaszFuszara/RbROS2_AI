# Budowanie i instalacja na Windowsie

> **Status: eksperymentalny.** Przy każdym pushu wersję Windows buduje i
> testuje na Linuksie workflow `.github/workflows/windows-wine.yml` (Wine,
> MSVC z VS 2022 Build Tools, Ruby mswin 3.4 i 4.0, te same binaria ROS 2).
> Na prawdziwym Windowsie (Windows Server 2022) instrukcję wykonuje workflow
> `.github/workflows/windows.yml`, uruchamiany ręcznie. Zgłoszenia problemów
> są mile widziane.

Platforma docelowa: **Windows 10/11 x64** i **ROS 2 Jazzy** (instalacja binarna).

## Ważne: wszystko kompiluje MSVC

Binaria ROS 2 dla Windowsa są budowane kompilatorem **MSVC** (Visual Studio).
`rclcpp` to biblioteka C++, a ABI C++ kompilatorów MSVC i MinGW są
niezgodne. Dlatego:

- **nie** używaj RubyInstaller (Ruby+Devkit, MSYS2/MinGW): `extconf.rb`
  przerywa wtedy budowę,
- użyj Ruby zbudowanego przez MSVC (**mswin**), krok 3.

Oficjalne paczki Ruby mswin są budowane przez **Visual Studio 2022** i ich
nagłówek `ruby/config.h` przyjmuje tylko kompilator `_MSC_VER` 1940–1959,
czyli **Visual Studio 2022 w wersji 17.10 lub nowszej**. Starszy kompilator
(w tym VS 2019) kończy budowę błędem `MSC version unmatch`. Biblioteki ROS 2
zbudowane VS 2019 można linkować kompilatorem VS 2022 (wspólne ABI MSVC
2015–2022).

## 1. Narzędzia

1. **Visual Studio 2022** (17.10+; wystarczą *Build Tools for Visual Studio
   2022*) z obciążeniem *Desktop development with C++*.
2. **pixi** (<https://pixi.sh/latest/>): menedżer zależności ROS 2 na Windowsie
   (Python, biblioteki z conda-forge).

## 2. Biblioteki ROS 2 (rclcpp)

Zainstaluj binarne ROS 2 Jazzy zgodnie z oficjalną instrukcją
<https://docs.ros.org/en/jazzy/Installation/Windows-Install-Binary.html>:
zależności przez pixi w `C:\pixi_ws`, a paczkę
`ros2-jazzy-*-windows-release-amd64.zip` rozpakowaną do
`C:\pixi_ws\ros2-windows` (domyślna ścieżka w `extconf.rb`).

Paczkę pobierz z <https://github.com/ros2/ros2/releases>. Ostatnie binaria
Windows ma wydanie **Patch Release 7** (`release-jazzy-20260128`); nowsze
wydania Jazzy nie zawierają już Windowsa. Jego `rclcpp_action` (28.1.16) nie
ma jeszcze `rclcpp_action::GenericClient` (od 28.1.18), więc gem kompiluje
wtedy dołączoną kopię tej klasy (komunikat
`using the bundled copy of rclcpp_action::GenericClient`). Testy potrzebują
pakietów `example_interfaces` i `composition`, które są w paczce.

## 3. Ruby mswin

Pobierz oficjalną paczkę mswin z
<https://cache.ruby-lang.org/pub/ruby/binaries/mswin64/>, np.
`ruby-3.4.13-x64-mswin64_140.zip`, rozpakuj ją do `C:\` i dodaj
`C:\ruby-3.4.13-x64-mswin64_140\bin` do `PATH`. Paczka zawiera już Bundlera.

Sprawdzenie (w nowym wierszu poleceń):

```bat
ruby -e "puts RUBY_PLATFORM"
bundle -v
```

Pierwsze polecenie musi zwrócić `x64-mswin64_140`.

## 4. Środowisko

Wszystkie dalsze polecenia (budowa **i** uruchamianie) wykonuj w
**x64 Native Tools Command Prompt for VS 2022** (menu Start), po załadowaniu
środowisk pixi i ROS 2:

```bat
cd /d C:\pixi_ws
pixi shell
call C:\pixi_ws\ros2-windows\local_setup.bat
```

`pixi shell` dodaje do `PATH` Pythona i biblioteki DLL zależności ROS 2
(potrzebne `local_setup.bat` i programom w czasie działania).
`local_setup.bat` ustawia `AMENT_PREFIX_PATH` (z niego `extconf.rb` bierze
katalogi `include\<pakiet>` i `lib`) oraz dodaje katalogi z DLL ROS 2 do
`PATH`. Brak RTI Connext DDS daje przy tym ostrzeżenie, które można pominąć.

## 5. Budowanie ze źródeł (rozwój)

```bat
git clone https://github.com/InzLukaszFuszara/RbROS2_AI.git
cd RbROS2_AI
bundle install
```

`bundle install` kompiluje rozszerzenia natywne zależności (np. `racc`,
`json`), więc też musi działać w wierszu poleceń z kroku 4.

```bat
bundle exec rake compile
bundle exec rake test
bundle exec rake rubocop
bundle exec rake rdoc
```

`extconf.rb` wykrywa MSVC i ustawia `/std:c++17 /EHs /bigobj /DNOMINMAX` (`/EHs`, nie `/EHsc`: `longjmp` Ruby rozwija na MSVC ramki C++, a przy `/EHsc` kompilator zakłada, że funkcje `extern "C"`, np. `rb_raise`, nie rzucają, co kończyło się segfaultem).

## 6. Instalacja gema

Z RubyGems (po opublikowaniu gema):

```bat
gem install rbros2
```

Albo z lokalnego źródła (`cmd` nie rozwija `*`, stąd pętla `for`):

```bat
gem build rbros2.gemspec
for %f in (rbros2-*.gem) do gem install --local %f
```

Kompilacja odbywa się przy instalacji, więc wykonuj ją w wierszu poleceń
z kroku 4.

## 7. Sprawdzenie

```bat
ruby -e "require 'rbros2'; RbROS2.init; n = RbROS2::Node.new('hello'); n.logger.info('ok'); RbROS2.shutdown"
```

## Problemy

| Objaw | Rozwiązanie |
| --- | --- |
| `missing ROS 2 library: rclcpp` | nie wykonano `call C:\pixi_ws\ros2-windows\local_setup.bat` lub ROS 2 jest w innym katalogu |
| `MSC version unmatch: 1940..1959 is expected` | kompilator inny niż VS 2022 17.10+ — użyj *x64 Native Tools Command Prompt for VS 2022* |
| `cl` nie jest rozpoznawane / `nmake` nie znaleziono | użyj *x64 Native Tools Command Prompt for VS 2022* |
| `link: extra operand` itp. | w `PATH` przed MSVC jest GNU `link.exe` (Git/MSYS); sprawdź `where link` |
| `LoadError: The specified module could not be found` | brak DLL ROS 2 lub zależności w `PATH` — wykonaj `pixi shell` i `local_setup.bat` przed uruchomieniem Ruby |
| `RubyInstaller (MinGW) Ruby cannot link against ROS 2 built with MSVC` | Ruby jest z MinGW (RubyInstaller) — użyj Ruby mswin (krok 3) |
