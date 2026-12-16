#!/usr/bin/env bash
# Prepares a Wine prefix laid out like a ROS 2 Windows install (BUILDING_WINE.md):
#   C:\ruby                         Ruby mswin ($RUBY_VERSION)
#   C:\pixi_ws\.pixi\envs\default   ROS 2 dependencies (pixi.toml of ros2/ros2, win-64)
#   C:\pixi_ws\ros2-windows         ROS 2 Jazzy binaries ($ROS_ZIP)
#   C:\pixi_ws\env.bat              MSVC ($MSVC_DIR, from msvc-wine) + pixi + ROS environment
# Needs: wine (WineHQ 11), micromamba, MSVC_DIR, RUBY_VERSION, ROS_ZIP, WINEPREFIX.
set -euo pipefail

C="$WINEPREFIX/drive_c"
wineboot -i >/dev/null 2>&1 || true

# The CRT of MSVC replaces Wine's builtin one: Ruby mswin checks ucrtbase.dll
# ("unexpected ucrtbase.dll" with Wine's).
cp "$MSVC_DIR"/Windows\ Kits/10/Redist/*/ucrt/DLLs/x64/ucrtbase.dll \
   "$MSVC_DIR"/VC/Redist/MSVC/*/x64/Microsoft.VC143.CRT/{vcruntime140,vcruntime140_1,msvcp140}.dll \
   "$C/windows/system32/"

# Ruby mswin.
curl -sSfL "https://cache.ruby-lang.org/pub/ruby/binaries/mswin64/ruby-$RUBY_VERSION-x64-mswin64_140.zip" -o /tmp/ruby.zip
rm -rf "$C/ruby" /tmp/ruby-unpacked
unzip -q /tmp/ruby.zip -d /tmp/ruby-unpacked
mv /tmp/ruby-unpacked/* "$C/ruby"

# ROS 2 dependencies: the packages of ros2/ros2's pixi.toml for win-64.
mkdir -p "$C/pixi_ws"
curl -sSfL https://raw.githubusercontent.com/ros2/ros2/refs/heads/jazzy/pixi.toml -o /tmp/pixi.toml
python3 "$(dirname "$0")/pixi_specs.py" /tmp/pixi.toml > /tmp/specs.txt
env_dir="$C/pixi_ws/.pixi/envs/default"
micromamba create -y -q -p "$env_dir" --platform win-64 -c conda-forge --file /tmp/specs.txt
# micromamba links noarch Python packages for a foreign platform into the
# Unix layout (lib/pythonX.Y/site-packages); Windows Python reads Lib/.
for dir in "$env_dir"/lib/python3*/site-packages; do
  [ -d "$dir" ] && cp -rn "$dir"/. "$env_dir/Lib/site-packages/"
done

# ROS 2 binaries.
rm -rf "$C/pixi_ws/ros2-windows" /tmp/ros2-unpacked
unzip -q "$ROS_ZIP" -d /tmp/ros2-unpacked
inner=(/tmp/ros2-unpacked/*)
if [ ${#inner[@]} -eq 1 ] && [ -d "${inner[0]}" ]; then mv "${inner[0]}" "$C/pixi_ws/ros2-windows"; else mv /tmp/ros2-unpacked "$C/pixi_ws/ros2-windows"; fi
grep '<version>' "$C/pixi_ws/ros2-windows/share/rclcpp_action/package.xml"

# Environment script (what vcvarsall.bat, pixi shell and local_setup.bat do).
win() { echo "Z:${1//\//\\}"; }
msvc=$(ls -d "$MSVC_DIR"/VC/Tools/MSVC/* | sort -V | tail -1)
kits="$MSVC_DIR/Windows Kits/10"
sdk=$(ls "$kits/Include" | sort -V | tail -1)
M=$(win "$msvc"); K=$(win "$kits")
E='C:\pixi_ws\.pixi\envs\default'
cat > "$C/pixi_ws/env.bat" <<BAT
@set "PATH=C:\\ruby\\bin;$E;$E\\Library\\bin;$E\\Scripts;$E\\Library\\usr\\bin;$M\\bin\\Hostx64\\x64;$K\\bin\\$sdk\\x64;%PATH%"
@set "INCLUDE=$M\\include;$K\\Include\\$sdk\\ucrt;$K\\Include\\$sdk\\um;$K\\Include\\$sdk\\shared;$K\\Include\\$sdk\\winrt"
@set "LIB=$M\\lib\\x64;$K\\Lib\\$sdk\\ucrt\\x64;$K\\Lib\\$sdk\\um\\x64"
@set "CONDA_PREFIX=$E"
@call C:\\pixi_ws\\ros2-windows\\local_setup.bat
BAT
sed -i 's/$/\r/' "$C/pixi_ws/env.bat"
cat "$C/pixi_ws/env.bat"
