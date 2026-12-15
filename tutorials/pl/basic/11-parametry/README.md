---
title: Parametry
summary: Deklarujesz parametry węzła z wartościami domyślnymi i opisem, a potem nadpisujesz je z wiersza poleceń.
---

Parametry to ustawienia węzła (liczby, teksty, wartości logiczne, tablice),
które można zmienić bez zmiany kodu - z wiersza poleceń, pliku YAML albo
w czasie działania.

## Kod

<!-- file: greeter.rb -->

## Jak to działa

- `declare_parameter(nazwa, wartość_domyślna)` deklaruje parametr. Typ
  wynika z wartości domyślnej: `String`, `Integer`, `Float`, `true/false`
  albo tablica.
- `descriptor:` przyjmuje opis parametru (`ParameterDescriptor`) jako `Hash`.
- `get_parameter(nazwa)` zwraca `RbROS2::Parameter`. Wartość odczytasz
  metodą `value` albo metodą typowaną: `as_string`, `as_int`, `as_double`,
  `as_bool`...
- `parameter?(nazwa)` sprawdza, czy parametr jest zadeklarowany.
- `describe_parameter(nazwa)` zwraca deskryptor z opisem.

## Uruchomienie

Z wartościami domyślnymi:

```bash
ruby greeter.rb
```

```text
[INFO] [...] [greeter]: Witaj, świecie.
[INFO] [...] [greeter]: Witaj, świecie.
Czy jest 'name': true, czy jest 'speed': false
Opis 'name': Kogo pozdrawiamy
```

Z wartościami z wiersza poleceń:

```bash
ruby greeter.rb --ros-args -p name:=Ruby -p repeat:=3 -p excited:=true
```

```text
[INFO] [...] [greeter]: Witaj, Ruby!
[INFO] [...] [greeter]: Witaj, Ruby!
[INFO] [...] [greeter]: Witaj, Ruby!
```

> Wartość z wiersza poleceń musi pasować do typu parametru:
> `-p repeat:=trzy` zakończy się wyjątkiem
> `RbROS2::Exceptions::InvalidParameterTypeException`.
