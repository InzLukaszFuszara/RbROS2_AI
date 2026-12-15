# Budowanie i instalacja na Windowsie

> **Status: eksperymentalny.** Instrukcja nie była jeszcze wykonana na
> prawdziwym Windowsie. Zweryfikowano ją z oficjalnymi instrukcjami ROS 2
> Jazzy i z paczką Ruby mswin (nagłówki, `rbconfig.rb`), a wymagania
> kompilatora MSVC zasymulowano na Linuksie (kolizje makr `windows.h`,
> linkowanie bez nierozwiązanych symboli). Zgłoszenia problemów są mile
> widziane.

Platforma docelowa: **Windows 10/11 x64** i **ROS 2 Jazzy**.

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
(w tym VS 2019) kończy budowę błędem `MSC version unmatch`.

## 1. Narzędzia

1. **Visual Studio 2022** (17.10+; wystarczą *Build Tools for Visual Studio
   2022*) z obciążeniem *Desktop development with C++* — do budowy gema.
2. Narzędzia wymagane do budowy ROS 2 (krok 2): instrukcja ROS zaleca
   **MSVC 2019** i podaje polecenie instalacji; VS 2019 i VS 2022 mogą być
   zainstalowane równolegle. Biblioteki DLL zbudowane VS 2019 można linkować
   kompilatorem VS 2022 (wspólne ABI MSVC 2015–2022).
3. **pixi** (<https://pixi.sh/latest/>): menedżer zależności ROS 2 na Windowsie
   (Python, biblioteki z conda-forge).

## 2. Biblioteki ROS 2 (rclcpp) — budowa ze źródeł

Gem wymaga `rclcpp_action` w wersji co najmniej **28.1.18**
(`rclcpp_action::GenericClient`, wydana 2026-03-25). Binarne paczki Jazzy dla
Windowsa jej nie zawierają: ostatnie binaria Windows pochodzą najpóźniej
z Patch Release 7 (2026-01-28), a Patch Release 8 (2026-06-18) nie ma już
binariów Windows (polityka końca wsparcia platform). Starsza instalacja
kończy budowę gema komunikatem `rclcpp_action >= 28.1.18 required`.

Zbuduj więc ROS 2 Jazzy ze źródeł zgodnie z oficjalną instrukcją
<https://docs.ros.org/en/jazzy/Installation/Alternatives/Windows-Development-Setup.html>
(MSVC, pixi w `C:\dev`, `vcs import` pliku `ros2.repos` z gałęzi `jazzy`,
`colcon build --merge-install`). Budowa trwa kilka godzin. Wynik trafia do
`C:\dev\ros2_jazzy\install` (domyślna ścieżka w `extconf.rb`) i zawiera też
pakiety `example_interfaces` i `composition` potrzebne testom.

Jeśli na <https://github.com/ros2/ros2/releases> pojawią się nowsze binaria
Windows, wersję sprawdzisz w `share\rclcpp_action\package.xml`; instalacja
binarna (`C:\pixi_ws\ros2-windows`, instrukcja
<https://docs.ros.org/en/jazzy/Installation/Windows-Install-Binary.html>)
działa wtedy tak samo, z `C:\pixi_ws` zamiast `C:\dev` w kroku 4.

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
cd /d C:\dev
pixi shell
call C:\dev\ros2_jazzy\install\local_setup.bat
```

`pixi shell` dodaje do `PATH` Pythona i biblioteki DLL zależności ROS 2
(potrzebne `local_setup.bat` i programom w czasie działania).
`local_setup.bat` ustawia `AMENT_PREFIX_PATH` (z niego `extconf.rb` bierze
katalogi `include\<pakiet>` i `lib`) oraz dodaje katalogi z DLL ROS 2 do `PATH`.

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

`extconf.rb` wykrywa MSVC i ustawia `/std:c++17 /EHsc /bigobj /DNOMINMAX`.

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
| `missing ROS 2 library: rclcpp` | nie wykonano `call C:\dev\ros2_jazzy\install\local_setup.bat` lub ROS 2 jest w innym katalogu |
| `rclcpp_action >= 28.1.18 required` | binaria ROS 2 są za stare — zbuduj ROS 2 ze źródeł (krok 2) |
| `MSC version unmatch: 1940..1959 is expected` | kompilator inny niż VS 2022 17.10+ — użyj *x64 Native Tools Command Prompt for VS 2022* |
| `cl` nie jest rozpoznawane / `nmake` nie znaleziono | użyj *x64 Native Tools Command Prompt for VS 2022* |
| `link: extra operand` itp. | w `PATH` przed MSVC jest GNU `link.exe` (Git/MSYS); sprawdź `where link` |
| `LoadError: The specified module could not be found` | brak DLL ROS 2 lub zależności w `PATH` — wykonaj `pixi shell` i `local_setup.bat` przed uruchomieniem Ruby |
| `RubyInstaller (MinGW) Ruby cannot link against ROS 2 built with MSVC` | Ruby jest z MinGW (RubyInstaller) — użyj Ruby mswin (krok 3) |
