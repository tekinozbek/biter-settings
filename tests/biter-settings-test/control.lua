-- Checks that the fields and the map always agree. A new headless map has no player, so the test copy
-- of the mod has a hook that changes fields and raises the event as if a player had pressed Confirm
-- (see run.sh). Results go to script-output/biter-settings-test.txt and the log; the last line is
-- "RESULT PASS" or "RESULT FAIL".

local OUT = "biter-settings-test.txt"
local STEP_TICKS = 3 -- the mod refreshes the fields one tick after a change

local function say(s)
  storage.lines[#storage.lines + 1] = s
  log(s)
  helpers.write_file(OUT, table.concat(storage.lines, "\n") .. "\n")
end
local function check(good, what)
  say((good and "PASS " or "FAIL ") .. what)
  if not good then storage.failed = true end
end
local function eq(got, want, what)
  local good = got == want
  if type(got) == "number" and type(want) == "number" then good = math.abs(got - want) <= 1e-6 * math.max(1e-6, math.abs(want)) end
  check(good, what .. " (" .. tostring(got) .. (good and "" or ", want " .. tostring(want)) .. ")")
end

local function field(name) return settings.global["bs-" .. name].value end
local function confirm(changes) remote.call("biter-settings-test-hook", "confirm", changes) end
local function evolution() return game.map_settings.enemy_evolution end
local function expansion() return game.map_settings.enemy_expansion end
local function nauvis() return game.surfaces.nauvis end
local function has_gleba() return script.active_mods["space-age"] ~= nil end

-- The nest control of a planet: its frequency and size.
local function nests(surface)
  for name, control in pairs(surface.map_gen_settings.autoplace_controls) do
    local wanted = surface.name == "nauvis" and name == "enemy-base"
      or surface.name ~= "nauvis" and name ~= "enemy-base" and prototypes.autoplace_control[name].category == "enemy"
    if wanted then return control end
  end
end

-- All the values on the map that the mod can change, by the name of the field.
local function map_values()
  local evo, exp = evolution(), expansion()
  local values = {
    ["evolution-enabled"] = evo.enabled,
    ["evolution-time"] = evo.time_factor * 1e7,
    ["evolution-destroy"] = evo.destroy_factor * 1e5,
    ["evolution-pollution"] = evo.pollution_factor * 1e7,
    ["expansion-enabled"] = exp.enabled,
    ["expansion-max-distance"] = exp.max_expansion_distance,
    ["expansion-min-group"] = exp.settler_group_min_size,
    ["expansion-max-group"] = exp.settler_group_max_size,
    ["expansion-min-cooldown"] = exp.min_expansion_cooldown / 3600,
    ["expansion-max-cooldown"] = exp.max_expansion_cooldown / 3600,
  }
  for _, name in ipairs({ "nauvis", "gleba" }) do
    local surface = game.surfaces[name]
    if surface then
      values[name .. "-peaceful"] = surface.peaceful_mode and "on" or "off"
      values[name .. "-base-frequency"] = nests(surface).frequency * 100
      values[name .. "-base-size"] = nests(surface).size * 100
    end
  end
  return values
end

local function same(a, b)
  if type(a) == "number" and type(b) == "number" then return math.abs(a - b) <= 1e-4 * math.max(1, math.abs(b)) end
  return a == b
end

-- Every field shows what is on the map.
local function check_fields(when)
  local wrong = {}
  for name, value in pairs(map_values()) do
    if not same(field(name), value) then
      wrong[#wrong + 1] = name .. " shows " .. tostring(field(name)) .. ", the map has " .. tostring(value)
    end
  end
  check(#wrong == 0, when .. ": the fields show what the map has" .. (wrong[1] and ": " .. table.concat(wrong, "; ") or ""))
end

-- Only these values on the map have changed since `before`.
local function check_changes(before, wanted, what)
  local wrong = {}
  for name, value in pairs(map_values()) do
    local want = wanted[name]
    if want == nil then want = before[name] end
    if not same(value, want) then wrong[#wrong + 1] = name .. " is " .. tostring(value) .. ", want " .. tostring(want) end
  end
  check(#wrong == 0, what .. (wrong[1] and ": " .. table.concat(wrong, "; ") or ""))
end

-- One change to one or more fields, and what must change on the map because of it (the same, if
-- not given). Everything else on the map must stay, and then the fields must show it all.
local function change(what, changes, wanted)
  local before
  return {
    function()
      before = map_values()
      confirm(changes)
      check_changes(before, wanted or changes, what)
    end,
    function() check_fields(what) end,
  }
end

local steps = {}
local function add(list) for _, step in ipairs(list) do steps[#steps + 1] = step end end

-- The first change was made just before the map was saved (see on_init), so its refresh of the fields has to
-- survive loading.
add({ function()
  eq(expansion().settler_group_max_size, 19, "a change right before saving is on the map")
  check_fields("after loading a save with a change that was just made")
end })

add(change("evolution off", { ["evolution-enabled"] = false }))
add(change("evolution on", { ["evolution-enabled"] = true }))
add(change("time factor", { ["evolution-time"] = 123.5 }))
add(change("destroy factor", { ["evolution-destroy"] = 0 }))
add(change("pollution factor", { ["evolution-pollution"] = 31 }))
add(change("expansion off", { ["expansion-enabled"] = false }))
add(change("expansion on", { ["expansion-enabled"] = true }))
add(change("expansion distance", { ["expansion-max-distance"] = 12 }))
add(change("group sizes", { ["expansion-min-group"] = 8, ["expansion-max-group"] = 30 }))
add(change("a minimum group above the maximum raises the maximum", { ["expansion-min-group"] = 40 },
  { ["expansion-min-group"] = 40, ["expansion-max-group"] = 40 }))
add(change("a maximum group below the minimum lowers the minimum", { ["expansion-max-group"] = 6 },
  { ["expansion-min-group"] = 6, ["expansion-max-group"] = 6 }))
add(change("cooldowns", { ["expansion-min-cooldown"] = 2.5, ["expansion-max-cooldown"] = 45 }))
add(change("a minimum cooldown above the maximum raises the maximum", { ["expansion-min-cooldown"] = 90 },
  { ["expansion-min-cooldown"] = 90, ["expansion-max-cooldown"] = 90 }))
add(change("a maximum cooldown below the minimum lowers the minimum", { ["expansion-max-cooldown"] = 3 },
  { ["expansion-min-cooldown"] = 3, ["expansion-max-cooldown"] = 3 }))
add(change("many fields at once", { ["evolution-time"] = 10, ["evolution-destroy"] = 20, ["expansion-enabled"] = false,
  ["nauvis-peaceful"] = "on", ["nauvis-base-size"] = 70 }))

add(change("peaceful mode off", { ["nauvis-peaceful"] = "off" }))
add(change("peaceful mode on", { ["nauvis-peaceful"] = "on" }))
add(change("base frequency, and peaceful mode stays on", { ["nauvis-base-frequency"] = 250 }))
add(change("base size", { ["nauvis-base-size"] = 50 }))
add(change("base size 0 for no new bases", { ["nauvis-base-size"] = 0 }))
add(change("-1 and Keep change nothing", { ["nauvis-base-frequency"] = -1, ["nauvis-base-size"] = -1, ["nauvis-peaceful"] = "keep" }, {}))

-- Only a player's change counts, so that the mod's own refresh of the fields never changes the map.
local before
add({
  function()
    before = map_values()
    remote.call("biter-settings-test-hook", "write", "evolution-time", 999)
  end,
  function()
    check_changes(before, {}, "a field written by a script doesn't change the map")
    confirm({ ["evolution-time"] = 77 })
  end,
  function()
    -- A value changed by another mod stays when the player changes another field.
    evolution().pollution_factor = 5 / 1e7
    confirm({ ["evolution-destroy"] = 88 })
    eq(evolution().pollution_factor, 5 / 1e7, "a value that another mod changed stays")
  end,
  function() check_fields("after another mod changed the map") end,
})

add({ function()
  local lines = table.concat(remote.call("biter-settings-test-hook", "biters"), "\n")
  check(lines:find("nauvis: evolution", 1, true) and lines:find("peaceful on", 1, true), "/biters shows Nauvis")
  check(lines:find("time 77 | destroy 88 | pollution 5", 1, true), "/biters shows the evolution factors")
  check(lines:find("cooldown 3.0-3.0 min", 1, true), "/biters shows the cooldowns")
end })

-- Gleba is not there until someone goes there.
local gleba_own
add({ function()
  if not has_gleba() then
    check(settings.global["bs-gleba-peaceful"] == nil, "no fields for Gleba without Space Age")
    return
  end
  eq(field("gleba-peaceful"), "keep", "before the first visit, Gleba keeps its own peaceful mode")
  eq(field("gleba-base-size"), -1, "before the first visit, Gleba keeps its own nest size")
  local own = game.planets.gleba.prototype.map_gen_settings
  for name, control in pairs(own.autoplace_controls) do
    if name ~= "enemy-base" and prototypes.autoplace_control[name].category == "enemy" then gleba_own = control end
  end
  confirm({ ["gleba-peaceful"] = "on", ["gleba-base-size"] = 30 })
end, function()
  if not has_gleba() then return end
  eq(field("gleba-base-size"), 30, "what is set for Gleba waits for the first visit")
  local gleba = game.planets.gleba.create_surface()
  eq(gleba.peaceful_mode, true, "on the first visit, Gleba gets its peaceful mode")
  eq(nests(gleba).size, 0.3, "and its nest size")
  eq(nests(gleba).frequency, tonumber(gleba_own.frequency) or 1, "and keeps its own nest frequency")
  check_fields("after the first visit to Gleba")
end })

add({
  function()
    confirm({ ["reset"] = true, ["evolution-time"] = 1 }) -- the reset wins
    check_changes(map_values(), storage.original, "reset puts everything back")
    eq(field("reset"), false, "and unticks its own box")
    if has_gleba() then
      eq(game.surfaces.gleba.peaceful_mode, false, "and Gleba gets back its own peaceful mode")
      eq(nests(game.surfaces.gleba).size, tonumber(gleba_own.size) or 1, "and its own nest size")
    end
  end,
  function() check_fields("after a reset") end,
})

script.on_init(function()
  storage.lines, storage.step = {}, 0
  storage.original = map_values()
  -- run.sh makes the map with these values, which are not the defaults of the game or of the fields.
  eq(evolution().time_factor, 80 / 1e7, "the map has its own time factor")
  eq(expansion().settler_group_max_size, 17, "and its own group size")
  eq(field("evolution-time"), 80, "the field shows the map's time factor")
  eq(field("expansion-max-group"), 17, "the field shows the map's group size")
  check_fields("when the mod is added")
  confirm({ ["expansion-min-group"] = 19 }) -- raises the maximum too, which its field shows only after the refresh
end)

script.on_nth_tick(STEP_TICKS, function(event)
  if event.tick == 0 or storage.done then return end
  storage.step = storage.step + 1
  local good, err = pcall(steps[storage.step])
  if not good then check(false, "error: " .. tostring(err)) end
  if storage.step == #steps then
    storage.done = true
    say(storage.failed and "RESULT FAIL" or "RESULT PASS")
  end
end)
