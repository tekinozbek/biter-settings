#!/usr/bin/env bash
# In-game test: runs a separate headless copy of Factorio with its own config and write-data
# folder (so it doesn't touch your saves or a running game), loads this mod and the
# biter-settings-test harness, and prints the harness's results.
#   bash tests/run.sh [path/to/factorio.exe]      (SPACE_AGE=1 to also load Space Age)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
exe="${1:-/c/Program Files (x86)/Steam/steamapps/common/Factorio/bin/x64/factorio.exe}"
# Headless Factorio has no sound, and doesn't know this option.
audio=--disable-audio; [[ "$exe" == *.exe ]] || audio=
work="${TMPDIR:-/tmp}/biter-settings-test-${SPACE_AGE:-0}"
rm -rf "$work" && mkdir -p "$work/mods/biter-settings" "$work/data"
win() { cygpath -m "$1" 2>/dev/null || echo "$1"; }
cat > "$work/config.ini" <<INI
[path]
read-data=__PATH__executable__/../../data
write-data=$(win "$work/data")
INI
cp -r "$repo"/{info.json,settings.lua,locale} "$work/mods/biter-settings/"
# Only a mod itself can change its map settings, and no script can press Confirm or type a command. So
# the test copy gets a way for the harness to do that.
{
  cat <<'LUA'
local biters
local real_commands = commands
local commands = { add_command = function(name, help, run) biters = run real_commands.add_command(name, help, run) end }
local printed
local rcon = { print = function(line) printed[#printed + 1] = line end }
LUA
  cat "$repo/control.lua"
  cat <<'LUA'

remote.add_interface("biter-settings-test-hook", {
  write = function(name, value) settings.global["bs-" .. name] = { value = value } end,
  -- The game writes every changed field first, and then raises one event for each.
  confirm = function(changes)
    local changed = script.get_event_handler(defines.events.on_runtime_mod_setting_changed)
    for name, value in pairs(changes) do settings.global["bs-" .. name] = { value = value } end
    for name in pairs(changes) do
      changed({ name = defines.events.on_runtime_mod_setting_changed, tick = game.tick, player_index = 1,
        setting = "bs-" .. name, setting_type = "runtime-global" })
    end
  end,
  biters = function()
    printed = {}
    biters({ name = "biters", tick = game.tick })
    return printed
  end,
})
LUA
} > "$work/mods/biter-settings/control.lua"
cp -r "$here/biter-settings-test" "$work/mods/biter-settings-test"
sa=false; [ "${SPACE_AGE:-0}" = 1 ] && sa=true
cat > "$work/mods/mod-list.json" <<JSON
{"mods":[{"name":"base","enabled":true},{"name":"quality","enabled":true},
{"name":"recycler","enabled":true},
{"name":"elevated-rails","enabled":$sa},{"name":"space-age","enabled":$sa},{"name":"biter-settings","enabled":true},{"name":"biter-settings-test","enabled":true}]}
JSON
# A map with its own values, so the test can see that the fields take them over.
sed -e 's/"time_factor": [0-9.]*/"time_factor": 0.000008/' -e 's/"settler_group_max_size": [0-9]*/"settler_group_max_size": 17/' \
  "$(dirname "$exe")/../../data/map-settings.example.json" > "$work/map-settings.json"
cfg="$(win "$work/config.ini")"; mods="$(win "$work/mods")"; save="$(win "$work/test.zip")"
"$exe" --config "$cfg" --mod-directory "$mods" --create "$save" --map-settings "$(win "$work/map-settings.json")" \
  > "$work/create.log" 2>&1 || { tail -20 "$work/create.log"; exit 1; }
"$exe" --config "$cfg" --mod-directory "$mods" --benchmark "$save" --benchmark-ticks 600 \
  $audio > "$work/bench.log" 2>&1 || true
out="$work/data/script-output/biter-settings-test.txt"
if [ -f "$out" ]; then cat "$out"; else echo "no results; see $work/bench.log"; tail -40 "$work/bench.log"; exit 1; fi
grep -q "RESULT PASS" "$out" || { grep -A3 "Error" "$work/bench.log" || true; exit 1; }
