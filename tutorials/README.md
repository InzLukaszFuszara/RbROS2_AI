# rbros2 tutorials

35 tutorials for the `rbros2` gem (ROS 2 Jazzy in Ruby) on three levels, in
two languages: Polish in `tutorials/pl/`, English in `tutorials/en/`
(*wersja polska: [README.pl.md](README.pl.md)*).

| Level | Directory | Count |
| --- | --- | --- |
| Basic | `tutorials/{pl,en}/basic/` | 20 |
| Intermediate | `tutorials/{pl,en}/intermediate/` | 10 |
| Expert | `tutorials/{pl,en}/expert/` | 5 |

Each tutorial is an `NN-name/` directory with:

- `README.md` - the tutorial text (a YAML header with `title` and `summary`);
  the marker `<!-- file: name.rb -->` inserts a file from the directory;
- `*.rb` scripts (and other files, e.g. `*.yaml`) that the reader runs;
- `tutorial.feature` - a Gherkin acceptance test (in the tutorial's language)
  that runs **the same commands** the reader types in a terminal.

## Website

Published at <https://inzlukaszfuszara.github.io/RbROS2_AI/> by the GitHub Actions workflow
`.github/workflows/pages.yml` on every push to `main` that changes
`tutorials/` (pull requests only build it).

The website (React + Bootstrap, Vite) in `tutorials/site/` reads the tutorial
files straight from their directories, so it shows exactly the code that is
tested. The PL/EN switch in the menu leads to the same page in the other
language.

```bash
cd tutorials/site
npm install
npm run dev     # preview at http://localhost:5173
npm run build   # static site in tutorials/site/dist (e.g. for GitHub Pages)
```

## How the tutorials are tested

The tutorials need `rbros2` 1.3.2 or newer.

Cucumber runs from the repository root, in an active ROS 2 Jazzy environment
with the packages `ros-jazzy-ros-base`, `ros-jazzy-example-interfaces` and
`ros-jazzy-composition` installed:

```bash
source /opt/ros/jazzy/setup.bash
bundle install
bundle exec rake compile
bundle exec cucumber                # all tutorials in both languages (cucumber.yml)
bundle exec cucumber tutorials/en                  # English version only
bundle exec cucumber tutorials/en/basic/06-publisher/tutorial.feature
bundle exec rake tutorials          # same as the first command, after compiling
```

Each scenario:

- runs in its tutorial's directory, and `bash` executes the commands - just
  like in the reader's terminal (`ruby talker.rb`, `ros2 topic echo ...`);
- loads the gem from the repository's `lib/`; with
  `RBROS2_TUTORIALS_INSTALLED_GEM=1` it uses the gem installed by
  `gem install rbros2`;
- gets its own `ROS_DOMAIN_ID` and `ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST`,
  so scenarios do not see each other or other computers on the network;
- stops the processes started "in the background" with Ctrl-C (SIGINT to the
  process group) at the end, and with SIGKILL if that does not help.

Environment variables: `TUTORIAL_TIMEOUT` (seconds per command, default 60),
`TUTORIAL_FIRST_DOMAIN_ID` (offset of the domain numbers).

On Windows (Ruby mswin, see [BUILDING_WINDOWS.md](../BUILDING_WINDOWS.md))
the commands run in Git Bash (`TUTORIAL_BASH`, default
`C:/Program Files/Git/bin/bash.exe`) and background processes are ended with
`taskkill /T /F`. Windows cannot send Ctrl-C to another process group, so
scenarios that press Ctrl-C are tagged `@ctrl_c` and skipped there:
`bundle exec cucumber --tags "not @ctrl_c"` (the Windows CI workflow
`windows.yml`, started by hand, runs this).

### Steps available in `.feature` files

Every step has an English and a Polish (`# language: pl`) wording; the
Polish one is listed in [README.pl.md](README.pl.md).

| Step | Meaning |
| --- | --- |
| `Given an active ROS 2 Jazzy environment with the rbros2 gem` | checks that `require 'rbros2'` works |
| `When I run "COMMAND"` | runs the command and waits for it to end |
| `When I start "COMMAND" in the background` | runs the command without waiting (e.g. a node) |
| `When I press Ctrl-C in "COMMAND"` | sends SIGINT to a background process |
| `Then the command succeeds` / `fails` | exit status of the last command |
| `Then the output contains "TEXT"` / `does not contain` | output of the last command |
| `Then the output matches "REGEX"` | output of the last command |
| `Then "COMMAND" prints "TEXT"` | waits until a background process prints the text |
| `Then "COMMAND" prints "TEXT" at least N times` | as above, repeatedly |
| `Then "COMMAND" prints a match of "REGEX"` | as above, a regular expression |
| `Then "COMMAND" has not printed "TEXT"` | the background process has not printed the text so far |
| `Then "COMMAND" exits successfully` | waits for a background process to end |
| `Then within N s the command "COMMAND" prints "TEXT"` | repeats the command (e.g. a `ros2` query racing with discovery) |

Step definitions: `tutorials/cucumber/step_definitions/`, environment:
`tutorials/cucumber/support/`.

## Licenses

Tutorial text (`README*.md`) - CC BY-SA 4.0; code (`*.rb`, `*.feature`, the
website) - GPL-3.0, like the rest of the repository.
