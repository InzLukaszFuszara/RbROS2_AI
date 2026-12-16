# KNOWLEDGE — zasady projektu RbROS2

Gem `rbros2` to bindingi Ruby do ROS 2 C++ API `rclcpp`
(<https://github.com/ros2/rclcpp>, dystrybucja referencyjna: **Jazzy**).

## Zakres

1. Wiążemy **wyłącznie** publiczne API `rclcpp`. Nie rozszerzamy jego
   funkcjonalności: żadnych dodatkowych metod, helperów ani zachowań, których
   nie ma w `rclcpp`.
2. Wersja 1.0 obejmuje sam pakiet `rclcpp`. Wersje 1.x dodają publiczne API
   pakietów towarzyszących z repozytorium `rclcpp` (Jazzy), na tych samych
   zasadach: `rclcpp_action` (1.1), `rclcpp_lifecycle` (1.2),
   `rclcpp_components` (1.3) — plan w `ROADMAP.md`. Inne pakiety ROS 2 są
   poza zakresem.
3. Elementy czysto C++ (szablony metaprogramowania, alokatory, `*_SharedPtr`,
   makra `*_STREAM`) oznaczamy w `ROADMAP.md` jako `n/d` i podajemy
   odpowiednik w Ruby lub uzasadnienie.
4. Pokrycie 100% w wersji 1.0 = każdy wiersz tabel 0.x w `ROADMAP.md` ma
   status `✅` albo `n/d`; w wersji 1.x — każdy wiersz jej sekcji.

## Architektura

- `ext/rbros2/` — rozszerzenie natywne C++17 (Ruby C API, bez Rice/FFI).
  Jeden plik `.cpp` na klasę `rclcpp`, wspólne narzędzia w `rbros2.hpp`.
- Obiekty `rclcpp` przechowywane jako `std::shared_ptr` w `TypedData`
  (`RbROS2::Wrap<T>`), zwalniane przez GC Ruby.
- Wyjątki C++ zamieniane na wyjątki Ruby w `guard` (`rbros2.hpp`). Wyjątek
  C++ nigdy nie może przejść przez ramkę Ruby. `exceptions.cpp` odwzorowuje
  typy `rclcpp::exceptions::*` (i `ParameterTypeException`,
  `UnsupportedEventTypeException`, `graph_listener::*`) na klasy
  `RbROS2::Exceptions::*` o tych samych nazwach, wszystkie pochodne
  `RbROS2::Error`; pola (`RCLErrorBase`, `NameValidationError`,
  `unknown_ros_args`) kopiowane są do zmiennych instancji. Wielodziedziczenie
  `RCLErrorBase` = moduł Ruby. Pole `RCLErrorBase::message` to `#rcl_message`
  (`Exception#message` to `what()`). Wyjątek Ruby jest budowany po wyjściu z
  bloku `catch`, a zgłaszany, gdy żaden obiekt C++ nie żyje na stosie.
- Operacje blokujące (`sleep_for`, `spin`, czekanie) zwalniają GVL
  (`rb_thread_call_without_gvl`).
- Callbacki Ruby (`RbROS2::Callback`, `callback.cpp`): Proc jest chroniony
  przed GC w rejestrze (znakowanym przez obiekt `T_DATA` z niezerowym
  wskaźnikiem danych — Ruby pomija funkcję `mark` przy wskaźniku `NULL`); wywołanie przejmuje GVL (`rb_thread_call_with_gvl`),
  gdy kod C++ działa bez GVL. Wyjątek Ruby z callbacku przerywa `spin` jako
  `RubyError` i jest ponownie zgłaszany w Ruby przez `guard`.
- Callback wywołany z wątku spoza Ruby (wątki `MultiThreadedExecutor`,
  obsługa sygnałów, `EventsExecutor` z osobnym wątkiem timerów) trafia do
  kolejki wątków Ruby „RbROS2 worker N” i czeka na wykonanie. Każdy wątek
  roboczy wykonuje jeden callback naraz; gdy wszystkie są zajęte, wątek
  „RbROS2 dispatcher” tworzy kolejny (pula rośnie do największej liczby
  jednocześnie czekających wątków `rclcpp`). Dzięki temu callbacki z różnych
  grup (lub z grupy `:reentrant`) działają współbieżnie jak zwykłe wątki Ruby
  (przeplatane przez GVL), a callback Ruby może czekać na wynik innego
  callbacku Ruby w tym samym procesie. Dispatcher wykonuje po kolei zadania
  asynchroniczne (`post_to_ruby`). Błąd takiego
  callbacku (oraz każdego callbacku w `MultiThreadedExecutor#spin`, gdzie
  `rclcpp` łączy własne wątki) nie może zwijać ramek C++: jest zapisywany,
  wszystkie kręcące się executory (`SpinScope`) dostają `cancel`, a metoda
  `spin*` zgłasza go ponownie (`raise_callback_error`). Kod Ruby nigdy nie
  działa równolegle (GVL), ale callbacki mogą się przeplatać. Po zniszczeniu VM (`ruby_vm_at_exit`) callbacki są
  pomijane. Pomijane są też callbacki wywołane przez destruktory w funkcjach
  zwalniania `TypedData` (`FreeScope` ustawia `freeing`; np. `~Node` wyłącza
  czas ROS i woła callbacki skoku czasu): przy wyjściu Ruby zwalnia wszystkie
  obiekty poza GC (`rb_during_gc()` jest fałszywe), a procy mogą być już
  zwolnione. Każda nowa funkcja `dfree` niszcząca obiekty `rclcpp` musi
  tworzyć `FreeScope`.
- Zamykanie (`callback.cpp`, `context.cpp`): `RbROS2.shutdown` i
  `Context#shutdown` działają bez GVL (`release_gvl`), bo inny wątek (obsługa
  sygnałów `rclcpp`) może trzymać `init_mutex_` kontekstu, czekając na wątek
  roboczy Ruby z callbackiem `on_shutdown`. Przy Ctrl-C wątek sygnałów
  `rclcpp` zamyka konteksty równolegle z wyjątkiem `Interrupt` w Ruby; procedura
  końcowa (`rb_set_end_proc`, przed zabiciem wątków Ruby) czeka na rozpoczęte
  zamknięcia (`shutdown` unieważnionego kontekstu czeka na mutex), a przy
  nieobsłużonym `SignalException` sama zamyka konteksty z
  `shutdown_on_signal`. Ważnych kontekstów poza tym nie zamyka: procedury
  `at_exit` (np. Minitest) mogą ich jeszcze używać.
- Wiadomości: typy ładowane w czasie działania (`Message.load`) przez
  `rclcpp::get_typesupport_library` + `rosidl_typesupport_introspection_cpp`;
  publikacja/subskrypcja przez `GenericPublisher`/`GenericSubscription` w
  postaci CDR (`rclcpp::SerializationBase`). Brak generowania kodu.
  Biblioteki typesupport (`typesupport_library`) ładowane są raz i nigdy
  nie zwalniane: wiadomości i future zwalniane przy kończeniu VM wciąż
  wołają ich funkcje (`fini_function`).
- Serwisy: Jazzy nie ma `GenericService`, a `GenericClient` nie obsługuje
  callbacku, więc `service.cpp` zawiera podklasy `rclcpp::ServiceBase` i
  `rclcpp::ClientBase` (inicjalizacja rcl jak w `rclcpp::Service`/`Client`),
  działające na buforach introspekcji. Request/Response to zwykłe klasy
  `Message` (`pkg/srv/Name_Request`).
- Parametry: wartości Ruby ↔ `rclcpp::ParameterValue` (typ wnioskowany;
  binarny `String` = `byte_array`; pusta tablica wymaga jawnego typu).
  Struktury `rcl_interfaces` konwertowane przez introspekcję
  (`struct_to_hash` / `struct_from_hash`), w Ruby opakowywane w `Message`.
  `Future` jest polimorficzny (`FutureHandle`/`TypedFuture<T>`), konwersję do
  obiektów Ruby dołącza `Future#attach`.
- Uchwyty callbacków (parametry, zdarzenia) trzeba przechowywać — jak w
  `rclcpp`, porzucenie uchwytu wyrejestrowuje callback.
- Oczekiwanie bez GVL: `rb_thread_call_without_gvl2`; jeśli czeka przerwanie
  Ruby, `without_gvl` rzuca `Interrupted`, a `guard` po zwinięciu ramek C++
  oddaje sterowanie Ruby (`rb_thread_check_ints`). Długie oczekiwania (future,
  `wait_for_service`) dzielone są na krótkie odcinki, by dało się je przerwać.
- Callbacki „listener” rmw (`on_new_message`, `on_new_qos_event`,
  `on_new_request`, `on_new_response`, `GuardCondition#on_trigger`) nie mogą
  blokować wątków middleware: `async_count_callback` kolejkuje je do
  dispatchera (`post_to_ruby`) i wraca od razu.
- `WaitSet`: `rclcpp` pozwala na jeden `WaitResult` naraz, więc wynik żyje do
  następnego `wait`, zmiany zestawu albo końca bloku `wait { }`; starsze wyniki
  mają `kind == :invalid`. Encje mapowane są z adresów natywnych na obiekty
  Ruby (`ObjectSpace::WeakMap`).
- `Waitable` w Ruby: gotowość przez wewnętrzny `GuardCondition` (`#trigger`),
  `take_data`/`execute` wywoływane jak callbacki; obiekt żyje do końca procesu
  (rejestr callbacków trzyma jego metody).
- Wiadomości wypożyczane: bez obsługi w middleware `LoanedMessage` używa
  zwykłej wiadomości i publikuje ją serializowaną (jak `rclcpp`).
- Statystyki topiców: subskrypcje są generyczne, więc `topics.cpp` tworzy
  `SubscriptionTopicStatistics`, wydawcę `statistics_msgs` i timer dokładnie
  jak `rclcpp::create_subscription` (biblioteka
  `statistics_msgs__rosidl_typesupport_cpp`).
- Introspekcja serwisów własnych klas `Service`/`Client` woła
  `rcl_*_configure_service_introspection` jak `rclcpp::Service`/`Client`.
- Obiekty-składowe opcji (`topic_stats_options`, `content_filter_options`)
  współdzielą pamięć opcji (aliasujący `shared_ptr`), więc zmiany działają.
- `spin*` (`RbROS2.spin*` i `Executor#spin*`) działają bez GVL przez
  `spin_executor`; przerwanie Ruby (Ctrl-C, `Thread#kill`) wywołuje
  `Executor::cancel`. Executory trzymają węzły słabo — jak w `rclcpp`, węzeł
  trzeba przechowywać.
- Interfejsy węzła (`node_interfaces.cpp`): obiekty `Node*Interface` trzymają
  aliasujący `shared_ptr` współdzielący własność węzła (interfejs utrzymuje
  węzeł). Metody grafu i parametrów są wspólne dla `Node` i
  `NodeGraphInterface` / `NodeParametersInterface` (`graph_interface(self)`,
  `parameters_interface(self)` wybierają interfejs po typie odbiorcy).
- Warianty makr logowania (`_once`, `_skipfirst`, `_throttle`, …): stan,
  który w C++ jest zmienną `static` rozwinięcia makra, w Ruby jest
  przechowywany per miejsce wywołania (plik:linia + wariant). Warunek liczony
  jest tylko, gdy poziom jest włączony (jak `RCUTILS_LOG_COND_NAMED`);
  kolejność dla `_skipfirst_throttle`: najpierw throttle, potem skipfirst.
- `QosOverridingOptions`: `Node#create_publisher` / `#create_subscription`
  wołają `rclcpp::detail::declare_qos_parameters` jak `rclcpp::create_publisher`
  / `create_subscription`; `create_generic_*` — jak w `rclcpp` — nie. Konstruktor
  C++ przyjmuje `initializer_list`, więc jest budowany przez tablicę funkcji dla
  każdej liczby polityk (`index_sequence`).
- Serwis z odroczoną odpowiedzią: callback Ruby zwraca `nil`, a natywna klasa
  `Service` wtedy nie wysyła odpowiedzi (`create_service(..., defer_response: true)`).
- Akcje (1.1, `action*.cpp`): typ akcji ładowany w czasie działania
  (`ActionType`: symbol `rosidl_typesupport_cpp__get_action_type_support_handle__*`
  z biblioteki typesupport i klasy `Message` dla `Goal`/`Result`/`Feedback` oraz
  wiadomości protokołu `*_SendGoal_*`, `*_GetResult_*`, `*_FeedbackMessage`;
  przesunięcia pól liczone raz). Serwer: podklasa `rclcpp_action::ServerBase`
  robiąca to co `Server<ActionT>` na buforach introspekcji; uchwyt celu:
  podklasa `ServerGoalHandleBase` (jak `ServerGoalHandle<ActionT>`, destruktor
  anuluje cel bez stanu końcowego — w Ruby przy GC). Klienci: `Client` i
  `GenericClient` w Ruby to oba `rclcpp_action::GenericClient` (Jazzy ≥ 28.1.18,
  `create_generic_client`); różnią się tylko sposobem podania typu. Przy
  starszym `rclcpp_action` (binaria Jazzy dla Windowsa: 28.1.16) `extconf.rb`
  włącza `RBROS2_COMPAT_GENERIC_CLIENT` i kompiluje kopię źródeł
  `GenericClient` z gałęzi jazzy (`generic_client_compat.*`, Apache-2.0,
  przestrzeń `rbros2::compat`; zmieniać tylko przez ponowne skopiowanie).
  `RBROS2_COMPAT_GENERIC_CLIENT=1 rake compile` (po `rm -rf tmp`) wymusza
  kopię na Linuksie; testy akcji muszą przechodzić w obu wariantach.
  Callbacki Ruby dostają tablice (`[goal_id, goal]`), warstwa Ruby zamienia je
  na klasy `Message`. Uwaga: `GenericClient` wywołuje callback feedbacku pod
  własnym mutexem; przy `MultiThreadedExecutor` callback działa w wątku
  roboczym Ruby, więc wywołanie z niego metod tego samego klienta (np.
  `async_cancel_goal`) zakleszczy się — w executorze jednowątkowym działa.
  Serwer i klienci są `Waitable` (`to_waitable` w `lowlevel.cpp` przyjmuje też
  je); wynik `take_data` to nieprzezroczysty `Action::WaitableData`.
- Węzły (1.2): metody wspólne `rclcpp::Node` i
  `rclcpp_lifecycle::LifecycleNode` są w module `RbROS2::NodeMethods`
  (natywne definiowane na module, wersje Ruby w `class`/`module NodeMethods`),
  który dołączają `Node` i `Lifecycle::LifecycleNode` (ta nie dziedziczy po
  `Node`, jak w C++). Bindingi wspólne wołają `with_node(self, [](auto & n) {…})`
  (`rbros2.hpp`), który podaje `shared_ptr` węzła właściwego typu; przeciążenia
  `rclcpp` przyjmujące interfejsy (executor, `spin*`, `create_timer`) dostają
  `node_base_interface(node)`. Metody, których `LifecycleNode` (Jazzy) nie ma,
  zostają tylko w `Node` (`create_generic_client`, `sub_namespace`, część grafu);
  różnice sygnatur (`create_wall_timer` bez `autostart`, `declare_parameters`
  bez `ignore_overrides`) — `if constexpr` w C++ i nadpisanie w Ruby.
- Lifecycle (1.2, `lifecycle.cpp`): natywna podklasa `LifecycleNode`
  (i `ManagedEntityInterface` / `SimpleManagedEntity`) nadpisuje wirtualne
  `on_*` i woła metody obiektu Ruby przez jeden proc-dyspozytor
  (`Lifecycle::DISPATCH`); obiekt Ruby jest szukany w `ObjectSpace::WeakMap`
  po adresie obiektu C++, więc C++ nie trzyma obiektu Ruby (brak cyklu), a
  po jego zwolnieniu działa implementacja bazowa C++. Protokół dyspozytora:
  `nil` (brak obiektu), `[wynik]` albo tekst błędu — `StandardError` /
  `NotImplementedError` z callbacku zamieniany jest na `std::runtime_error`,
  który `rclcpp_lifecycle` loguje i kończy przejściem `:error` (jak wyjątek
  C++); inne wyjątki Ruby przechodzą jako `RubyError`. `State` / `Transition`
  zwracane do Ruby są zawsze kopiami posiadającymi własne struktury rcl
  (kopie z maszyny stanów wskazywałyby pamięć węzła). `LifecyclePublisher<MessageT>`
  jest szablonem, więc gem ma `LifecycleGenericPublisher`
  (`SimpleManagedEntity` + `GenericPublisher`, tworzony jak w
  `rclcpp::create_publisher`, z dodaniem do encji zarządzanych); w Ruby
  `LifecyclePublisher < Publisher` sprawdza aktywność przed publikacją.
- Komponenty (1.3, `components.cpp`): `ComponentManager` w Ruby jest
  podklasą `Node` (typ `TypedData` to typ potomny typu `Node`, więc `with_node`
  i bindingi węzła działają). Natywna podklasa `NativeManager<Manager>`
  (`Manager` = `ComponentManager` albo `ComponentManagerIsolated<ExecutorT>`
  dla czterech executorów z 0.5) nadpisuje wirtualne
  `get_component_resources`, `create_component_factory`, `create_node_options`,
  `add_node_to_executor`, `remove_node_from_executor`, `on_*_node` i woła obiekt
  Ruby przez dyspozytora jak w 1.2 (`Components::DISPATCH`, `WeakMap` po
  adresie). Dyspozytor zwraca `nil`, gdy klasa Ruby nie nadpisuje metody — wtedy
  od razu działa implementacja bazowa C++ (bez kodu Ruby); `super` w Ruby woła
  `native_base_*` (`ManagerHooks`). Protokół: `nil`, `[wynik]` albo
  `[nil, tekst, czy_ComponentManagerException]` — `ComponentManagerException`
  z Ruby staje się wyjątkiem C++ tego typu (żądanie `load_node` kończy się
  błędem z jego treścią), inny `StandardError` — `std::runtime_error`.
  Żądania i odpowiedzi usług przechodzą jako Hash (introspekcja
  `composition_interfaces/srv/*_Request`), w Ruby jako `Message` i `RequestId`.
  `native_base_on_load_node` / `on_unload_node` / `*_node_to_executor` działają
  bez GVL: `ComponentManagerIsolated` łączy (`join`) wątki komponentów, których
  callbacki Ruby czekają na GVL. Z tego samego powodu `dfree` menedżera
  izolowanego niszczy go w osobnym wątku, a podczas kończenia Ruby (flaga z
  `rb_set_end_proc`) celowo go nie niszczy (wątki komponentów wciąż działają,
  a `class_loader` jest już sprzątany — wcześniej `double free`).
  `NodeFactory` z Ruby: `NativeNodeFactory` wołający `create_node_instance`
  obiektu Ruby; fabryka oddana do C++ trzyma obiekt Ruby (`Callback`) przez
  czas użycia. `NodeInstanceWrapper.new(node)` trzyma węzeł Ruby (`RubyNode`:
  `Callback` + `shared_ptr` węzła C++); `node_instance` rozpoznaje takie
  instancje po adresie (rejestr), inne zwraca jako `Components::NodeInstance`.
  Obiekty Ruby pochodzące z menedżera (fabryki C++, wrappery, instancje,
  interfejsy) trzymają go w `@manager`, bo kod komponentu C++ żyje w
  bibliotece `class_loader` menedżera. Klasy węzłów Ruby dla
  `NodeFactoryTemplate` mają konstruktor `initialize(options)` jak `NodeT` w C++.
  `node_base_interface(VALUE)` (`rbros2.hpp`) przyjmuje też `NodeBaseInterface`.
- Nagłówki ROS dołączane przez `-isystem` (ich ostrzeżenia nie są nasze).
- `lib/rbros2/*.rb` — cienka warstwa Ruby: wartości domyślne argumentów,
  rdoc, konwersje symboli. Bez logiki biznesowej.

## Nazewnictwo (C++ → Ruby)

| Reguła | C++ | Ruby |
| --- | --- | --- |
| przestrzeń nazw | `rclcpp::` | `RbROS2::` |
| przestrzenie pakietów 1.x | `rclcpp_action::`, `rclcpp_lifecycle::`, `rclcpp_components::` | `RbROS2::Action::`, `RbROS2::Lifecycle::`, `RbROS2::Components::` |
| kilka callbacków w argumentach | `create_server(..., handle_goal, handle_cancel, handle_accepted)` | argumenty słownikowe z `Proc` (`handle_goal:`) |
| parametr wyjściowy `T&` obok wyniku | `trigger_transition(t, cb_return_code)` | `with_return_code: true` → `[wynik, kod]` |
| getter `get_x()` | `get_name()` | `name` |
| setter `set_x(v)` | `set_level(l)` | `level=` |
| predykat `is_x()` / `bool` | `is_valid()`, `ok()` | `valid?`, `ok?` |
| enum | `Logger::Level::Info` | `:info` |
| nazwy metod | `snake_case` | bez zmian |
| `std::chrono` / `Duration` | `std::chrono::nanoseconds` | `RbROS2::Duration` |
| `argc/argv` | `int, char**` | `Array<String>` |
| callback w argumencie | `create_x(..., callback)` | blok: `create_x(...) { }` |
| `set_on_x_callback(cb)` | `set_on_reset_callback` | `on_reset { }` |
| parametry opcjonalne po callbacku | `group`, `autostart` | argumenty słownikowe |
| getter/setter przeciążony | `qos.history()` / `qos.history(p)` | jak w C++: `history` / `history(p)` |
| `nullptr` (domyślny kontekst) | `nullptr` | `nil` |
| przestrzeń `rclcpp::exceptions` | `rclcpp::exceptions::RCLError` | `RbROS2::Exceptions::RCLError` |
| przeciążenie callbacku nierozróżnialne w Ruby | odroczona odpowiedź serwisu | argument słownikowy (`defer_response: true`) |
| nazwy klas | `executors::SingleThreadedExecutor` | bez zmian: `Executors::SingleThreadedExecutor` |
| pole / getter typu `bool` | `InitOptions::shutdown_on_signal`, `Event::check()` | `shutdown_on_signal?`, `check?` |
| predykat z `has_` / `is_` | `has_parameter(name)` | bez przedrostka: `parameter?(name)` (Ruby Style Guide) |
| `get_x(arg)` / `set_x(arg)` zwracające wynik | `get_parameter(name)`, `set_parameters(list)` | bez zmian (`x=` gubi wynik, `x(arg)` myli z getterem) |

Od 0.9.0 API jest zamrożone (`ROADMAP.md`): zmiana nazwy lub sygnatury
publicznej metody wymaga decyzji właściciela projektu. Nazwy zaplanowane dla
1.x w `ROADMAP.md` są propozycją do potwierdzenia przy implementacji.

## Jakość kodu

- `rubocop` bez wyjątków (`bundle exec rake rubocop`), konfiguracja w
  `.rubocop.yml`; styl: Ruby Style Guide, `frozen_string_literal`,
  krótkie metody, argumenty słownikowe dla opcji;
  `Naming/AccessorMethodName` wyłączony — nazwy metod odwzorowują `rclcpp`.
- Każda publiczna klasa/metoda ma komentarz **rdoc** (także metody natywne —
  dokumentowane w `lib/rbros2/*.rb` dyrektywą `##` + `:method:`).
- Testy jednostkowe: **Minitest** w `test/`, jeden plik na klasę.
  Testy integracyjne między procesami: `test/integration/` (uruchamiają
  skrypty z `examples/` jako osobne procesy; zdalne nazwy przez remapowanie,
  by testy nie przeszkadzały sobie nawzajem).
- Przykłady: `examples/*.rb` (uruchamialne, objęte `rubocop`).
  Testy uruchamiamy **raz dla nowego kodu** (`rake test TEST=...`),
  nie powtarzamy pełnego zestawu bez potrzeby.
- Kod C++: C++17, bez ostrzeżeń `-Wall -Wextra`.
- Zdarzenia grafu w testach: `rmw_fastrtps` ma jeden graph guard condition na
  kontekst, więc `GraphListener` kontekstu powiadamia tylko pierwszy z jego
  węzłów z żywym `graph_event` (zachowanie `rclcpp`/`rmw`, nie gema). Test
  czekający na zmianę grafu tworzy węzeł we własnym kontekście.

## Środowisko

- Wymagane: ROS 2 Jazzy (`/opt/ros/jazzy` lub `AMENT_PREFIX_PATH`), Ruby ≥ 3.1.
- Sprawdzone wersje Ruby: 3.2, 3.4 i 4.0 (4.0.10: kompilacja bez
  ostrzeżeń, wszystkie testy i scenariusze Cucumber, także z
  `--enable-frozen-string-literal`). Workflow `.github/workflows/linux.yml`
  testuje 3.2, 3.4 i 4.0. Gem nie używa API usuniętych w Ruby 4.0 (Ractor,
  `rb_path_check`, `ObjectSpace._id2ref`, gemy przeniesione z default do
  bundled). `GC.stress` na Ruby 3.3 wywraca sam interpreter (błąd
  `vm_track_constant_cache` przy samym `require`), więc testy pamięci z
  `GC.stress` rób na Ruby 3.4+.
- Budowa: `BUILDING_LINUX.md`, `BUILDING_WINE.md` (wersja Windows budowana na Linuksie przez Wine + MSVC).
- Windows (MSVC) wymaga, by każda biblioteka, której symbole rozszerzenie
  używa bezpośrednio, była na liście `have_library` w `extconf.rb` (linker
  MSVC nie szuka ich w zależnościach innych DLL). Na Linuksie sprawdza to
  linkowanie z `-Wl,-z,defs` (dopisane do polecenia linkera z `make -n V=1`).
  Lista katalogów `include\<pakiet>` w `extconf.rb` też jest jawna.
- Na Windowsie `long` ma 32 bity, więc Fixnum ma 31 bity i adres obiektu
  C++ jako Integer jest Bignumem (nowy obiekt przy każdej konwersji).
  `ObjectSpace::WeakMap` porównuje klucze po tożsamości, dlatego klucze
  rejestrów (Lifecycle, Components, WaitSet) to Float (`address_key` w
  `rbros2.hpp`, flonum). Nie używać `ULL2NUM(adres)` jako klucza WeakMap.
- Wersję Windows testuje przy każdym pushu `.github/workflows/windows-wine.yml`
  na Ubuntu: Wine (WineHQ stable), MSVC z msvc-wine (`vsdownload.py --major 17`,
  w cache), Ruby mswin 3.4 i 4.0, zależności z `pixi.toml` ros2/ros2 instalowane
  przez `micromamba create --platform win-64` i binaria Jazzy
  (`release-jazzy-20260128`); prefiks Wine ma układ z `BUILDING_WINE.md`
  (`.github/wine/setup.sh`, polecenia przez `.github/wine/run.sh`). Pułapki:
  Ruby mswin wymaga natywnego `ucrtbase.dll` (z Windows SDK,
  `WINEDLLOVERRIDES`), micromamba kładzie pakiety noarch Pythona do
  `lib/pythonX.Y/site-packages` (setup.sh kopiuje je do `Lib\site-packages`),
  a w poleceniach `run.sh` nie wolno używać `%` (cmd rozwija `%...%`). Bez
  Cucumbera tutoriali (brak Git Bash pod Wine). W skryptach cmd `bundle` i
  `gem` (pliki .bat/.cmd) trzeba wołać przez `call`.
- Decyzja właściciela: przy pushu wersję Windows testuje tylko Wine
  (`windows-wine.yml`). Runner Windows (`windows.yml`: binaria ROS, Ruby
  mswin z cache.ruby-lang.org, domyślnie 4.0.10, testy, Cucumber, benchmark)
  uruchamia się wyłącznie ręcznie (`workflow_dispatch`, pole `ruby`).
- Na mswin `ruby.h` dołącza pełne `<windows.h>`: makra typu `ERROR` kolidują
  z identyfikatorami ROS; `rbros2.hpp` je usuwa (`#undef`).
- MSVC kompiluje z `/EHs` (nie `/EHsc`): `longjmp` Ruby (`rb_raise`) rozwija
  na Windowsie ramki C++ jak wyjątek, a przy `/EHsc` kompilator zakłada, że
  funkcje `extern "C"` nie rzucają, i rozwijanie woła destruktory obiektów,
  których nie było (segfault).
- `rb_thread_call_without_gvl2` nie woła funkcji, gdy ustawiona jest dowolna
  flaga przerwania, także flaga timera (na Windowsie co 100 ms).
  `without_gvl` wtedy obsługuje flagi (`rb_thread_check_ints`) i ponawia;
  bez tego np. `spin_until_future_complete` zwracał od razu `:interrupted`.
- Testy: `rake test`, lint: `rake rubocop`, dokumentacja: `rake rdoc`.

## Wydania

- Wersjonowanie: Semantic Versioning od 1.0.0 (zmiana łamiąca API → nowa
  wersja główna, wymaga decyzji właściciela projektu).
- Każda wersja dopisuje sekcję do `CHANGELOG.md` (format Keep a Changelog)
  i zmienia `RbROS2::VERSION` (`lib/rbros2/version.rb`).
- Publikacja (właściciel, wymaga konta RubyGems z MFA), po scaleniu PR wersji
  do `main`, w aktywnym środowisku ROS 2:

  ```bash
  git checkout main && git pull
  bundle exec rake rubocop test
  gem build rbros2.gemspec
  gem push rbros2-X.Y.Z.gem
  git tag -a vX.Y.Z -m "rbros2 X.Y.Z" && git push origin vX.Y.Z
  ```

  Następnie GitHub release z tagu `vX.Y.Z` z sekcją wersji z `CHANGELOG.md`.

## Licencje

- Kod (`ext/`, `lib/`, `test/`, pliki budowania): GPL-3.0-only (`LICENSE`).
- Dokumentacja (`*.md`): CC BY-SA 4.0 (`LICENSE-CC-BY-SA-4.0`).
- Nowe zależności muszą być zgodne z GPL-3.0 (np. Apache-2.0, MIT, BSD).

## Praca z Claude

- Oszczędzanie tokenów: zmiany przyrostowe, bez czytania całych plików gdy
  wystarczy fragment, bez powtarzania testów dla niezmienionego kodu.
- Po każdej wersji aktualizować status w `ROADMAP.md`.
