# Tutoriale rbros2

35 tutoriali gemu `rbros2` (ROS 2 Jazzy w Ruby) na trzech poziomach, w dwóch
językach: po polsku w `tutorials/pl/`, po angielsku w `tutorials/en/`
(*English version: [README.md](README.md)*).

| Poziom | Katalog | Liczba |
| --- | --- | --- |
| Podstawowy | `tutorials/{pl,en}/basic/` | 20 |
| Średnio zaawansowany | `tutorials/{pl,en}/intermediate/` | 10 |
| Ekspercki | `tutorials/{pl,en}/expert/` | 5 |

Każdy tutorial to katalog `NN-nazwa/` z plikami:

- `README.md` - treść tutorialu (nagłówek YAML z `title` i `summary`);
  znacznik `<!-- file: nazwa.rb -->` wstawia w tym miejscu plik z katalogu;
- skrypty `*.rb` (i inne pliki, np. `*.yaml`), które czytelnik uruchamia;
- `tutorial.feature` - test akceptacyjny w Gherkinie (w języku tutorialu), który
  wykonuje **te same polecenia**, które czytelnik wpisuje w terminalu.

## Strona WWW

Opublikowana pod adresem <https://inzlukaszfuszara.github.io/RbROS2_AI/> przez workflow GitHub Actions
`.github/workflows/pages.yml` przy każdym pushu do `main` zmieniającym
`tutorials/` (w pull requestach strona jest tylko budowana).

Strona (React + Bootstrap, Vite) w `tutorials/site/` czyta pliki tutoriali
bezpośrednio z katalogów, więc pokazuje dokładnie ten kod, który jest testowany.
Przełącznik PL/EN w menu prowadzi do tej samej strony w drugim języku.

```bash
cd tutorials/site
npm install
npm run dev     # podgląd na http://localhost:5173
npm run build   # statyczna strona w tutorials/site/dist (np. dla GitHub Pages)
```

## Jak testujemy tutoriale

Tutoriale wymagają `rbros2` w wersji 1.3.2 lub nowszej.

Testy uruchamia Cucumber z katalogu głównego repozytorium, w aktywnym
środowisku ROS 2 Jazzy z zainstalowanymi pakietami `ros-jazzy-ros-base`,
`ros-jazzy-example-interfaces` i `ros-jazzy-composition`:

```bash
source /opt/ros/jazzy/setup.bash
bundle install
bundle exec rake compile
bundle exec cucumber                # wszystkie tutoriale w obu językach (cucumber.yml)
bundle exec cucumber tutorials/pl                  # tylko wersja polska
bundle exec cucumber tutorials/pl/basic/06-wydawca/tutorial.feature
bundle exec rake tutorials          # to samo co pierwsze polecenie, po kompilacji
```

Każdy scenariusz:

- działa w katalogu swojego tutorialu, a polecenia wykonuje `bash` - tak jak
  w terminalu czytelnika (`ruby talker.rb`, `ros2 topic echo ...`);
- ładuje gem z katalogu `lib/` repozytorium; z `RBROS2_TUTORIALS_INSTALLED_GEM=1`
  używa gemu zainstalowanego przez `gem install rbros2`;
- dostaje własny `ROS_DOMAIN_ID` i `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST`,
  więc scenariusze nie widzą siebie nawzajem ani innych komputerów w sieci;
- procesy uruchomione „w tle” kończy na końcu klawiszami Ctrl-C (SIGINT
  do grupy procesów), a gdy to nie pomoże - SIGKILL.

Zmienne środowiskowe: `TUTORIAL_TIMEOUT` (sekundy na jedno polecenie,
domyślnie 60), `TUTORIAL_FIRST_DOMAIN_ID` (przesunięcie numerów domen).

Na Windowsie (Ruby mswin, zob. [BUILDING_WINDOWS.md](../BUILDING_WINDOWS.md))
polecenia wykonuje Git Bash (`TUTORIAL_BASH`, domyślnie
`C:/Program Files/Git/bin/bash.exe`), a procesy w tle kończy `taskkill /T /F`.
Windows nie wyśle Ctrl-C do innej grupy procesów, więc scenariusze naciskające
Ctrl-C mają tag `@ctrl_c` i są tam pomijane:
`bundle exec cucumber --tags "not @ctrl_c"` (tak uruchamia je workflow `windows.yml` CI Windows, uruchamiany ręcznie).

### Kroki dostępne w plikach `.feature`

Każdy krok ma wersję polską (`# language: pl`) i angielską; tabela podaje
polskie brzmienie, angielskie jest w [README.md](README.md).

| Krok | Znaczenie |
| --- | --- |
| `Zakładając aktywne środowisko ROS 2 Jazzy z gemem rbros2` | sprawdza, czy `require 'rbros2'` działa |
| `Jeżeli wykonam "POLECENIE"` | uruchamia polecenie i czeka na jego koniec |
| `Jeżeli uruchomię w tle "POLECENIE"` | uruchamia polecenie bez czekania (np. węzeł) |
| `Jeżeli naciśnę Ctrl-C w "POLECENIE"` | wysyła SIGINT do procesu z tła |
| `Wtedy polecenie kończy się sukcesem` / `błędem` | kod wyjścia ostatniego polecenia |
| `Wtedy wyjście zawiera "TEKST"` / `nie zawiera` | wyjście ostatniego polecenia |
| `Wtedy wyjście pasuje do wzorca "REGEX"` | wyjście ostatniego polecenia |
| `Wtedy "POLECENIE" wypisze "TEKST"` | czeka, aż proces z tła wypisze tekst |
| `Wtedy "POLECENIE" wypisze "TEKST" co najmniej N razy` | jw., wielokrotnie |
| `Wtedy "POLECENIE" wypisze wzorzec "REGEX"` | jw., wyrażenie regularne |
| `Wtedy "POLECENIE" nie wypisze "TEKST"` | proces z tła nie wypisał dotąd tekstu |
| `Wtedy "POLECENIE" kończy się sukcesem` | czeka na koniec procesu z tła |
| `Wtedy w ciągu N s polecenie "POLECENIE" wypisze "TEKST"` | powtarza polecenie (np. zapytanie `ros2` czekające na wykrycie węzła) |

Definicje kroków: `tutorials/cucumber/step_definitions/`, środowisko:
`tutorials/cucumber/support/`.

## Licencje

Treść tutoriali (`README*.md`) - CC BY-SA 4.0; kod (`*.rb`, `*.feature`,
strona) - GPL-3.0, jak reszta repozytorium.
