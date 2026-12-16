---
title: Parameters
summary: Declare node parameters with default values and a description, then override them from the command line.
---

Parameters are node settings (numbers, strings, booleans, arrays) that can
be changed without changing the code - from the command line, a YAML file or
at run time.

## Code

<!-- file: greeter.rb -->

## How it works

- `declare_parameter(name, default_value)` declares a parameter. Its type
  follows from the default value: `String`, `Integer`, `Float`, `true/false`
  or an array.
- `descriptor:` takes the parameter description (`ParameterDescriptor`) as a
  `Hash`.
- `get_parameter(name)` returns an `RbROS2::Parameter`. Read the value with
  `value` or a typed method: `as_string`, `as_int`, `as_double`, `as_bool`...
- `parameter?(name)` checks whether the parameter is declared.
- `describe_parameter(name)` returns the descriptor with the description.

## Running it

With the default values:

```bash
ruby greeter.rb
```

```text
[INFO] [...] [greeter]: Hello, world.
[INFO] [...] [greeter]: Hello, world.
Has 'name': true, has 'speed': false
Description of 'name': Who we greet
```

With values from the command line:

```bash
ruby greeter.rb --ros-args -p name:=Ruby -p repeat:=3 -p excited:=true
```

```text
[INFO] [...] [greeter]: Hello, Ruby!
[INFO] [...] [greeter]: Hello, Ruby!
[INFO] [...] [greeter]: Hello, Ruby!
```

> A value from the command line must match the parameter type:
> `-p repeat:=three` ends with
> `RbROS2::Exceptions::InvalidParameterTypeException`.
