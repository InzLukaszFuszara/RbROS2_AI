#!/usr/bin/env bash
# Runs a cmd.exe command line under Wine, in the environment of env.bat
# (setup.sh), in the current directory: run.sh ruby -v
set -uo pipefail
bat=$(mktemp --suffix=.bat)
dir="Z:$(pwd | tr / '\\')"
printf '@call C:\\pixi_ws\\env.bat >NUL\r\n@cd /d "%s"\r\n%s\r\n@exit /b %%errorlevel%%\r\n' "$dir" "$*" > "$bat"
wine cmd /c "Z:$(echo "$bat" | tr / '\\')"
status=$?
rm -f "$bat"
exit $status
