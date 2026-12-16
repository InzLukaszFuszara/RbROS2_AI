---
title: Węzeł zarządzany (lifecycle)
summary: Tworzysz węzeł z cyklem życia, który publikuje tylko gdy jest aktywny, i sterujesz nim narzędziem ros2 lifecycle.
---

Węzeł zarządzany (*lifecycle node*) przechodzi przez stany
`unconfigured` → `inactive` → `active` (i z powrotem), a zewnętrzny
nadzorca decyduje, kiedy go skonfigurować i aktywować. Dzięki temu system
startuje w przewidywalnej kolejności.

## Kod

<!-- file: managed_camera.rb -->

## Jak to działa

- Klasa dziedziczy po `RbROS2::Lifecycle::LifecycleNode` i nadpisuje metody
  przejść: `on_configure`, `on_activate`, `on_deactivate`, `on_cleanup`,
  `on_shutdown` (oraz `on_error`). Każda zwraca `:success`, `:failure`
  albo `:error`.
- `create_publisher` w węźle zarządzanym zwraca `LifecyclePublisher`, który
  publikuje tylko po aktywacji. `super` w `on_activate`/`on_deactivate`
  aktywuje i dezaktywuje wszystkie takie wydawców.
- `activated?` pozwala nie tworzyć wiadomości, gdy i tak nie zostaną wysłane.
- Węzeł udostępnia usługi `/camera/change_state`, `/camera/get_state` itd.,
  których używa narzędzie `ros2 lifecycle`. Przejścia możesz też wywołać z
  kodu: `node.configure`, `node.activate`, `node.deactivate`...

## Uruchomienie

```bash
ruby managed_camera.rb
```

```text
[INFO] [...] [camera]: Stan początkowy: unconfigured
```

W drugim terminalu przeprowadź węzeł przez cykl życia:

```bash
ros2 lifecycle get /camera          # unconfigured [1]
ros2 lifecycle set /camera configure
ros2 lifecycle set /camera activate
ros2 topic echo --once /frames std_msgs/msg/String
ros2 lifecycle set /camera deactivate
ros2 lifecycle set /camera cleanup
ros2 lifecycle get /camera          # unconfigured [1]
```

Każde `set` odpowiada `Transitioning successful`, a `topic echo` pokaże
np. `data: klatka 4`. Listę dozwolonych przejść z bieżącego stanu pokaże
`ros2 lifecycle list /camera`.
