---
title: Plik parametrów YAML
summary: Ładujesz parametry węzła z pliku YAML, deklarujesz grupy parametrów i czytasz plik w kodzie.
---

Przy wielu parametrach wygodniej trzymać je w pliku YAML niż podawać w
wierszu poleceń. Ten sam format czytają `ros2 run`, pliki launch i
`ros2 param load`.

## Kod

Plik parametrów - klucz najwyższego poziomu to pełna nazwa węzła:

<!-- file: robot.yaml -->

Węzeł:

<!-- file: drive.rb -->

Odczyt pliku w kodzie:

<!-- file: inspect_yaml.rb -->

## Jak to działa

- `declare_parameters('wheels', { 'count' => 2, ... })` deklaruje parametry
  `wheels.count` i `wheels.radius` - zagnieżdżone klucze YAML łączą się
  kropką.
- `get_parameters('wheels')` z prefiksem zwraca `Hash` nazwa => wartość
  (bez prefiksu).
- `--ros-args --params-file robot.yaml` nadpisuje wartości domyślne
  wartościami z pliku dla pasujących węzłów (klucz `/drive` albo `/**`
  dla wszystkich).
- `RbROS2.parameter_map_from_yaml_file(plik)` zwraca `Hash`
  węzeł => tablica `Parameter`, bez tworzenia węzła.

## Uruchomienie

Bez pliku:

```bash
ruby drive.rb
```

```text
Koła: 2 x 0.05 m
Prędkość: 0.5 m/s, nazwa: robot
```

Z plikiem:

```bash
ruby drive.rb --ros-args --params-file robot.yaml
```

```text
Koła: 4 x 0.08 m
Prędkość: 1.5 m/s, nazwa: łazik
```

Odczyt pliku:

```bash
ruby inspect_yaml.rb
```

```text
/drive: max_speed=1.5, name=łazik, wheels.count=4, wheels.radius=0.08
```

> Parametry działającego węzła zapiszesz do pliku poleceniem
> `ros2 param dump /drive > drive.yaml`.
