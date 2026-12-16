# Budowanie wersji Windows na Linuksie (Wine + MSVC)

Wersję Windows gema (Ruby **mswin**, rozszerzenie skompilowane przez **MSVC**,
binaria **ROS 2 Jazzy dla Windowsa**) budujemy i testujemy na Linuksie: kompilator
MSVC z Visual Studio 2022 Build Tools pobiera [msvc-wine](https://github.com/mstorsjo/msvc-wine),
a kompilator, Ruby, ROS 2 i testy uruchamia [Wine](https://www.winehq.org/).
Tak samo robi workflow `.github/workflows/windows-wine.yml` (Ruby 3.4 i 4.0,
ok. 10 minut z MSVC w cache), korzystając ze skryptów z `.github/wine/`, których
używa też ta instrukcja.

Instrukcja dla **Ubuntu 24.04 (Noble)**; **Bazzite**: sekcja [Bazzite](#bazzite).
Na prawdziwym Windowsie (runner `windows-2022`, bez Wine, z testami Cucumber)
gem sprawdza workflow `.github/workflows/windows.yml`, uruchamiany tylko
ręcznie (Actions → Windows → Run workflow, pole `ruby` z wersją Ruby mswin,
domyślnie 4.0.10).

## Ważne: wszystko kompiluje MSVC

Binaria ROS 2 dla Windowsa są budowane kompilatorem **MSVC**. `rclcpp` to
biblioteka C++, a ABI C++ kompilatorów MSVC i MinGW są niezgodne. Dlatego:

- **nie** używaj RubyInstaller (Ruby+Devkit, MSYS2/MinGW): `extconf.rb`
  przerywa wtedy budowę,
- używaj Ruby zbudowanego przez MSVC (**mswin**, krok 4).

Oficjalne paczki Ruby mswin są budowane przez **Visual Studio 2022** i ich
nagłówek `ruby/config.h` przyjmuje tylko kompilator `_MSC_VER` 1940–1959,
czyli **VS 2022 17.10 lub nowszy**. msvc-wine z `--major 17` pobiera
najnowszy VS 2022 (MSVC 14.44, `_MSC_VER` 1944) i Windows SDK 10.0.26100.
Biblioteki ROS 2 zbudowane VS 2019 można linkować kompilatorem VS 2022
(wspólne ABI MSVC 2015–2022).

`extconf.rb` wykrywa MSVC i ustawia `/std:c++17 /EHs /bigobj /DNOMINMAX`
(`/EHs`, nie `/EHsc`: `longjmp` Ruby rozwija na MSVC ramki C++, a przy
`/EHsc` kompilator zakłada, że funkcje `extern "C"`, np. `rb_raise`, nie
rzucają, co kończyło się segfaultem).

## 1. Wine (WineHQ stable)

Wine 9.0 z repozytorium Ubuntu pada przy Ruby mswin (`double free or
corruption`), dlatego potrzebne jest Wine 11 z repozytorium WineHQ:

```bash
sudo dpkg --add-architecture i386
sudo mkdir -pm755 /etc/apt/keyrings
curl -fsSL https://dl.winehq.org/wine-builds/winehq.key | sudo gpg --dearmor -o /etc/apt/keyrings/winehq-archive.key
sudo curl -fsSL -o /etc/apt/sources.list.d/winehq-noble.sources https://dl.winehq.org/wine-builds/ubuntu/dists/noble/winehq-noble.sources
sudo apt-get update
sudo apt-get install -y --install-recommends winehq-stable
sudo apt-get install -y msitools python3 git curl unzip bzip2
```

Sprawdzenie: `/opt/wine-stable/bin/wine --version` (`wine-11.x`).

## 2. Zmienne środowiskowe

Zapisz je w pliku i wczytuj w każdej nowej powłoce:

```bash
cat > ~/rbros2-wine.env <<'EOF'
export PATH="/opt/wine-stable/bin:$HOME/micromamba/bin:$PATH"
export WINEPREFIX="$HOME/.wine-rbros2"     # osobny prefiks Wine
export WINEDEBUG=-all
export WINEDLLOVERRIDES="ucrtbase,vcruntime140,vcruntime140_1,msvcp140=n,b"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/xdg-$(id -u)}"
export MSVC_DIR="$HOME/msvc"               # MSVC z msvc-wine (krok 3)
export MAMBA_ROOT_PREFIX="$HOME/micromamba"
export RUBY_VERSION=3.4.13                 # paczka Ruby mswin (krok 4)
export ROS_ZIP="$HOME/Downloads/ros2-jazzy-windows-release-amd64.zip"
EOF
source ~/rbros2-wine.env
mkdir -p "$XDG_RUNTIME_DIR"
```

`WINEDLLOVERRIDES` każe Wine używać natywnego CRT Microsoftu zamiast
wbudowanego: Ruby mswin sprawdza `ucrtbase.dll` i z wersją Wine kończy się
błędem `unexpected ucrtbase.dll`. Natywne biblioteki kopiuje do prefiksu
skrypt z kroku 6.

## 3. MSVC (msvc-wine)

```bash
git clone --depth 1 https://github.com/mstorsjo/msvc-wine ~/msvc-wine
python3 ~/msvc-wine/vsdownload.py --major 17 --accept-license --architecture x64 --dest "$MSVC_DIR"
```

`--accept-license` oznacza akceptację licencji Visual Studio Build Tools
(<https://visualstudio.microsoft.com/license-terms/>). Pobieranie ma kilka GB
i trwa kilkanaście minut; katalog `$MSVC_DIR` można potem używać wielokrotnie.

## 4. Ruby mswin

Nie trzeba go pobierać ręcznie: skrypt z kroku 6 pobiera paczkę
`ruby-$RUBY_VERSION-x64-mswin64_140.zip` z
<https://cache.ruby-lang.org/pub/ruby/binaries/mswin64/> i rozpakowuje ją do
`C:\ruby` w prefiksie Wine. Gem jest testowany na Ruby mswin 3.4 i 4.0
(np. `RUBY_VERSION=4.0.10`). Paczka zawiera Bundlera.

## 5. micromamba i binaria ROS 2

Zależności ROS 2 dla Windowsa (Python, biblioteki z conda-forge, te same co
w `pixi.toml` repozytorium ros2/ros2) instaluje micromamba dla platformy
`win-64`:

```bash
mkdir -p ~/micromamba
curl -sSfL https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xj -C ~/micromamba bin/micromamba
micromamba --version
```

Binaria ROS 2 pobierz ze strony wydania
<https://github.com/ros2/ros2/releases/tag/release-jazzy-20260128>: plik
kończący się na `windows-release-amd64.zip`, zapisany pod ścieżką `$ROS_ZIP`
(albo `gh release download release-jazzy-20260128 -R ros2/ros2 -p '*windows-release-amd64.zip' -O "$ROS_ZIP"`).

To ostatnie wydanie Jazzy (**Patch Release 7**) z binariami Windows; nowsze go
nie zawierają. Jego `rclcpp_action` (28.1.16) nie ma jeszcze
`rclcpp_action::GenericClient` (od 28.1.18), więc gem kompiluje dołączoną kopię
tej klasy (komunikat `using the bundled copy of rclcpp_action::GenericClient`).
Pakiety `example_interfaces` i `composition`, potrzebne testom, są w paczce.

## 6. Prefiks Wine

W katalogu repozytorium:

```bash
git clone https://github.com/InzLukaszFuszara/RbROS2_AI.git
cd RbROS2_AI
.github/wine/setup.sh
```

Skrypt (kilka minut) tworzy prefiks Wine o układzie instalacji ROS 2 na Windowsie:

| Ścieżka w Wine | Zawartość |
| --- | --- |
| `C:\ruby` | Ruby mswin `$RUBY_VERSION` |
| `C:\pixi_ws\.pixi\envs\default` | zależności ROS 2 (micromamba, `win-64`) |
| `C:\pixi_ws\ros2-windows` | binaria ROS 2 Jazzy z `$ROS_ZIP` (domyślna ścieżka w `extconf.rb`) |
| `C:\pixi_ws\env.bat` | `PATH`, `INCLUDE`, `LIB` dla MSVC + środowisko pixi + `local_setup.bat` ROS 2 |
| `C:\windows\system32` | natywny CRT (`ucrtbase.dll`, `vcruntime140*.dll`, `msvcp140.dll`) z `$MSVC_DIR` |

Zmiana wersji Ruby: ustaw inne `RUBY_VERSION` i uruchom skrypt ponownie.

## 7. Polecenia Windows: `run.sh`

`.github/wine/run.sh 'polecenie'` wykonuje polecenie `cmd.exe` pod Wine w
bieżącym katalogu, po `call C:\pixi_ws\env.bat` (odpowiednik *x64 Native Tools
Command Prompt for VS 2022* + `pixi shell` + `local_setup.bat`) i zwraca jego
kod wyjścia:

```bash
.github/wine/run.sh "ruby -e \"puts RUBY_DESCRIPTION\""   # ... [x64-mswin64_140]
.github/wine/run.sh 'cl'                                   # Microsoft (R) C/C++ ... 19.44
```

Polecenia nie mogą zawierać `%` (`cmd.exe` rozwija `%...%` w plikach `.bat`),
a programy wsadowe (`gem`, `bundle`) wywołuje się przez `call`. Brak RTI
Connext DDS daje ostrzeżenie `local_setup.bat`, które można pominąć.

## 8. Budowanie

```bash
mkdir -p tmp/wine
cd tmp/wine
../../.github/wine/run.sh 'ruby ..\..\ext\rbros2\extconf.rb && nmake'
cp rbros2.so ../../lib/rbros2/
cd ../..
```

Kompilacja trwa kilka minut. `rubocop` i `rdoc` nie zależą od platformy,
uruchamiaj je natywnie na Linuksie (`BUILDING_LINUX.md`).

## 9. Testy

```bash
.github/wine/run.sh ruby .github/workflows/run_tests.rb
```

`run_tests.rb` uruchamia każdy plik testów w osobnym procesie z limitem
czasu, więc zawieszenie jednego pliku nie ukrywa wyników pozostałych.
Pojedynczy plik: `.github/wine/run.sh ruby -Ilib -Itest test/test_node.rb`.
Testy Ctrl-C (`test/integration/test_shutdown.rb`) są na Windowsie pomijane.

Benchmark (czasy w µs; pod Wine wolniejsze niż na Linuksie, ale porównywalne
między wersjami gema):

```bash
.github/wine/run.sh ruby -Ilib examples/benchmark.rb
```

### Tutoriale (Cucumber)

Scenariusze tutoriali wykonują polecenia czytelnika przez **Git Bash**
(`TUTORIAL_BASH`), którego środowisko MSYS2 nie działa stabilnie pod Wine.
Dlatego pod Wine testów Cucumber nie uruchamiamy (nie robi tego też CI);
tutoriale sprawdza `bundle exec cucumber` na Linuksie (`BUILDING_LINUX.md`,
sekcja „Tutoriale”). Na prawdziwym Windowsie z Git Bash i Ruby mswin działają
poleceniem `bundle exec cucumber --tags "not @ctrl_c"` (Windows nie wyśle
Ctrl-C do innej grupy procesów); szczegóły w `tutorials/README.pl.md`.

## 10. Instalacja gema i sprawdzenie

```bash
.github/wine/run.sh 'call gem build rbros2.gemspec'
.github/wine/run.sh "call gem install --local $(ls rbros2-*.gem)"
repo=$(pwd)
cd /tmp
"$repo/.github/wine/run.sh" "ruby -e \"require 'rbros2'; RbROS2.init; n = RbROS2::Node.new('hello'); n.logger.info('ok'); RbROS2.shutdown\""
```

Sprawdzenie wykonuje się poza repozytorium, więc ładuje zainstalowany gem. Instalacja kompiluje rozszerzenie,
więc wymaga środowiska z `env.bat`, które `run.sh` ładuje.

## Bazzite

Bazzite to niemodyfikowalny system oparty na Fedora Atomic. Wszystko
(Wine, MSVC, micromamba) instalujemy w kontenerze
[Distrobox](https://docs.bazzite.gg/Installing_and_Managing_Software/Distrobox/)
z Ubuntu 24.04 — tak jak w `BUILDING_LINUX.md`, ale w osobnym kontenerze, by
Wine z architekturą i386 nie mieszał się z instalacją ROS 2 dla Linuksa:

```bash
distrobox create --name rbros2-wine --image docker.io/library/ubuntu:24.04 --home ~/distrobox/rbros2-wine
distrobox enter rbros2-wine
```

W kontenerze najpierw:

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg
```

a potem kroki 1–10 bez zmian (`sudo` działa w kontenerze bez zmian w
systemie gospodarza). Pliki z kroku 2 (`~/rbros2-wine.env`), MSVC
(`~/msvc`) i prefiks Wine (`~/.wine-rbros2`) trafiają do
`~/distrobox/rbros2-wine` gospodarza; tam też sklonuj repozytorium.
Plik ROS 2 pobrany przeglądarką na gospodarzu skopiuj do
`~/distrobox/rbros2-wine/Downloads/` albo ustaw `ROS_ZIP` na jego ścieżkę
przez `/run/host` (Distrobox montuje tam system plików gospodarza), np.
`/run/host/var/home/<użytkownik>/Downloads/...`. Każda nowa sesja:

```bash
distrobox enter rbros2-wine
source ~/rbros2-wine.env
```

Wine z Flatpaka lub Bottles (dostępne w Bazzite) nie jest potrzebne;
instrukcja używa WineHQ z kontenera, tego samego co CI.

## Problemy

| Objaw | Rozwiązanie |
| --- | --- |
| `double free or corruption` / `free(): invalid pointer` przy starcie Ruby | Wine z Ubuntu (9.0) — zainstaluj WineHQ stable (krok 1) i sprawdź, że `/opt/wine-stable/bin` jest pierwsze w `PATH` |
| `unexpected ucrtbase.dll` | brak `WINEDLLOVERRIDES` (krok 2) lub natywnego CRT w prefiksie — uruchom ponownie `.github/wine/setup.sh` |
| `MSC version unmatch: 1940..1959 is expected` | MSVC starszy niż VS 2022 17.10 — pobierz ponownie z `--major 17` (krok 3) |
| `cl` / `nmake` nie jest rozpoznawane | polecenie uruchomione bez `run.sh` (brak `env.bat`) lub zły `MSVC_DIR` przy `setup.sh` |
| `missing ROS 2 library: rclcpp` | brak `C:\pixi_ws\ros2-windows` — sprawdź `ROS_ZIP` i uruchom ponownie `setup.sh` |
| `No module named 'packaging'` (polecenie `ros2`) | stary prefiks — `setup.sh` kopiuje pakiety Pythona do `Lib\site-packages`; uruchom go ponownie |
| `NameError` lub pusty argument w poleceniu `run.sh` | polecenie zawiera `%` (np. `%q(...)`) — użyj innych cudzysłowów |
| `LoadError: The specified module could not be found` | brak DLL ROS 2 lub zależności w `PATH` — uruchamiaj Ruby przez `run.sh` |
| `RubyInstaller (MinGW) Ruby cannot link against ROS 2 built with MSVC` | Ruby z MinGW (RubyInstaller) — użyj Ruby mswin (krok 4) |
| Bazzite: `apt-get: command not found` | polecenia wykonujesz na gospodarzu — najpierw `distrobox enter rbros2-wine` |
