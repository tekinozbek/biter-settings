local TAG = "[Biter Settings] "
local TICKS_PER_MINUTE = 60 * 60
-- Map generator screen units: time and pollution x 10^-7, destroy x 10^-5.
local SCALE = { time_factor = 1e7, destroy_factor = 1e5, pollution_factor = 1e7 }
local ALL_PLANETS = { "nauvis", "gleba" }

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function exists(name) return settings.global["bs-" .. name] ~= nil end
local function get(name) return settings.global["bs-" .. name].value end

local function round(x, digits)
  local m = 10 ^ digits
  return math.floor(x * m + 0.5) / m
end

-- Write a setting from script (shows the map's real value in the field).
-- Script writes raise on_runtime_mod_setting_changed with no player_index,
-- which the handler ignores.
local function put(name, value)
  local full = "bs-" .. name
  local current = settings.global[full]
  if not current then return end
  if type(value) == "number" then
    local proto = prototypes.mod_setting[full]
    if proto.minimum_value and value < proto.minimum_value then value = proto.minimum_value end
    if proto.maximum_value and value > proto.maximum_value then value = proto.maximum_value end
  end
  if current.value ~= value then settings.global[full] = { value = value } end
end

-- Planets this mod has settings for (Gleba only with Space Age).
local function planets()
  local list = {}
  for _, p in ipairs(ALL_PLANETS) do
    if exists(p .. "-peaceful") then list[#list + 1] = p end
  end
  return list
end

-- The planet's enemy nest autoplace control: "enemy-base" on Nauvis,
-- otherwise the planet's own control in the "enemy" category.
local function enemy_control(planet, mgs)
  local controls = mgs.autoplace_controls
  if not controls then return nil end
  if planet == "nauvis" then
    return controls["enemy-base"] and "enemy-base" or nil
  end
  local names = {}
  for name in pairs(controls) do
    local proto = prototypes.autoplace_control[name]
    if name ~= "enemy-base" and proto and proto.category == "enemy" then
      names[#names + 1] = name
    end
  end
  table.sort(names)
  return names[1]
end

local function read_planet(planet, surface)
  local mgs = surface.map_gen_settings
  local name = enemy_control(planet, mgs)
  local ctrl = name and mgs.autoplace_controls[name]
  return {
    peaceful = surface.peaceful_mode,
    frequency = ctrl and tonumber(ctrl.frequency),
    size = ctrl and tonumber(ctrl.size),
  }
end

---------------------------------------------------------------------------
-- Map -> fields
---------------------------------------------------------------------------

local function sync_map_fields()
  local evo = game.map_settings.enemy_evolution
  put("evolution-enabled", evo.enabled)
  put("evolution-time", round(evo.time_factor * SCALE.time_factor, 4))
  put("evolution-destroy", round(evo.destroy_factor * SCALE.destroy_factor, 4))
  put("evolution-pollution", round(evo.pollution_factor * SCALE.pollution_factor, 4))

  local exp = game.map_settings.enemy_expansion
  put("expansion-enabled", exp.enabled)
  put("expansion-max-distance", exp.max_expansion_distance)
  put("expansion-min-group", exp.settler_group_min_size)
  put("expansion-max-group", exp.settler_group_max_size)
  put("expansion-min-cooldown", round(exp.min_expansion_cooldown / TICKS_PER_MINUTE, 2))
  put("expansion-max-cooldown", round(exp.max_expansion_cooldown / TICKS_PER_MINUTE, 2))
end

-- Only for planets that exist; unvisited planets keep "keep" / pending values.
local function sync_planet_fields(planet)
  local surface = game.surfaces[planet]
  if not surface then return end
  local v = read_planet(planet, surface)
  put(planet .. "-peaceful", v.peaceful and "on" or "off")
  if v.frequency then put(planet .. "-base-frequency", round(v.frequency * 100, 1)) end
  if v.size then put(planet .. "-base-size", round(v.size * 100, 1)) end
end

local function sync_all()
  sync_map_fields()
  for _, p in pairs(planets()) do sync_planet_fields(p) end
end

---------------------------------------------------------------------------
-- Fields -> map
---------------------------------------------------------------------------

-- Each setting writes only its own map value, so values changed elsewhere
-- (console, other mods) and values the fields round aren't touched.
local function apply_map_key(name)
  local evo = game.map_settings.enemy_evolution
  local exp = game.map_settings.enemy_expansion
  if name == "evolution-enabled" then
    evo.enabled = get(name)
  elseif name == "evolution-time" then
    evo.time_factor = get(name) / SCALE.time_factor
  elseif name == "evolution-destroy" then
    evo.destroy_factor = get(name) / SCALE.destroy_factor
  elseif name == "evolution-pollution" then
    evo.pollution_factor = get(name) / SCALE.pollution_factor
  elseif name == "expansion-enabled" then
    exp.enabled = get(name)
  elseif name == "expansion-max-distance" then
    exp.max_expansion_distance = get(name)
  elseif name == "expansion-min-group" then
    local v = get(name)
    if exp.settler_group_max_size < v then exp.settler_group_max_size = v end
    exp.settler_group_min_size = v
  elseif name == "expansion-max-group" then
    local v = get(name)
    if exp.settler_group_min_size > v then exp.settler_group_min_size = v end
    exp.settler_group_max_size = v
  elseif name == "expansion-min-cooldown" then
    local v = math.max(1, math.floor(get(name) * TICKS_PER_MINUTE))
    if exp.max_expansion_cooldown < v then exp.max_expansion_cooldown = v end
    exp.min_expansion_cooldown = v
  elseif name == "expansion-max-cooldown" then
    local v = math.max(1, math.floor(get(name) * TICKS_PER_MINUTE))
    if exp.min_expansion_cooldown > v then exp.min_expansion_cooldown = v end
    exp.max_expansion_cooldown = v
  end
end

local function apply_peaceful(planet)
  local surface = game.surfaces[planet]
  local mode = get(planet .. "-peaceful")
  if surface and mode ~= "keep" then surface.peaceful_mode = (mode == "on") end
end

-- which: "frequency", "size", or nil for both. -1 means keep.
local function apply_bases(planet, which)
  local surface = game.surfaces[planet]
  if not surface then return end
  local freq = (which ~= "size") and get(planet .. "-base-frequency") or -1
  local size = (which ~= "frequency") and get(planet .. "-base-size") or -1
  if freq < 0 and size < 0 then return end
  local mgs = surface.map_gen_settings
  local name = enemy_control(planet, mgs)
  if not name then return end
  local ctrl = mgs.autoplace_controls[name]
  if freq >= 0 then ctrl.frequency = freq / 100 end
  if size >= 0 then ctrl.size = size / 100 end
  mgs.peaceful_mode = surface.peaceful_mode -- don't let the write-back touch peaceful mode
  surface.map_gen_settings = mgs
end

---------------------------------------------------------------------------
-- Originals (for "Reset")
---------------------------------------------------------------------------

local function snapshot_map()
  local evo = game.map_settings.enemy_evolution
  local exp = game.map_settings.enemy_expansion
  storage.original_map = {
    evolution = {
      enabled = evo.enabled,
      time_factor = evo.time_factor,
      destroy_factor = evo.destroy_factor,
      pollution_factor = evo.pollution_factor,
    },
    expansion = {
      enabled = exp.enabled,
      max_expansion_distance = exp.max_expansion_distance,
      settler_group_min_size = exp.settler_group_min_size,
      settler_group_max_size = exp.settler_group_max_size,
      min_expansion_cooldown = exp.min_expansion_cooldown,
      max_expansion_cooldown = exp.max_expansion_cooldown,
    },
  }
end

local function snapshot_planet(planet)
  local surface = game.surfaces[planet]
  if surface and not storage.original_planets[planet] then
    storage.original_planets[planet] = read_planet(planet, surface)
  end
end

local SCHEMA = 2

-- Wipes storage left by earlier builds of this mod and re-records the originals.
local function ensure_storage()
  if storage.schema ~= SCHEMA then
    for k in pairs(storage) do storage[k] = nil end
    storage.schema = SCHEMA
    storage.original_planets = {}
    snapshot_map()
    storage.sync_pending = true -- fields may hold placeholders from an old build
  end
  for _, p in pairs(planets()) do snapshot_planet(p) end
end

-- Refreshing the fields is deferred to the next tick: one "Confirm" in the
-- settings GUI raises one event per changed setting, and refreshing after the
-- first would overwrite the player's other edits before they're applied.
local function on_sync_tick()
  script.on_nth_tick(1, nil)
  storage.sync_pending = nil
  sync_all()
end

local function request_sync()
  storage.sync_pending = true
  script.on_nth_tick(1, on_sync_tick)
end

local function reset()
  local o = storage.original_map
  for k, v in pairs(o.evolution) do game.map_settings.enemy_evolution[k] = v end
  for k, v in pairs(o.expansion) do game.map_settings.enemy_expansion[k] = v end

  for _, p in pairs(planets()) do
    local surface = game.surfaces[p]
    local orig = storage.original_planets[p]
    if surface and orig then
      surface.peaceful_mode = orig.peaceful
      local mgs = surface.map_gen_settings
      local name = enemy_control(p, mgs)
      if name and orig.frequency then
        mgs.autoplace_controls[name].frequency = orig.frequency
        mgs.autoplace_controls[name].size = orig.size
        mgs.peaceful_mode = surface.peaceful_mode
        surface.map_gen_settings = mgs
      end
    end
    -- Clear pending values for unvisited planets.
    put(p .. "-peaceful", "keep")
    put(p .. "-base-frequency", -1)
    put(p .. "-base-size", -1)
  end

  put("reset", false)
  sync_all()
  game.print(TAG .. "Enemy settings reset to the values from when the mod was added.")
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

script.on_init(function()
  ensure_storage()
  storage.sync_pending = nil
  put("reset", false)
  sync_all() -- fields now show the map's real values; nothing on the map changed
end)

-- After game/mod updates, re-read the map so the fields match it.
script.on_configuration_changed(function()
  ensure_storage()
  storage.sync_pending = nil
  sync_all()
end)

script.on_load(function()
  if storage.sync_pending then script.on_nth_tick(1, on_sync_tick) end
end)

script.on_event(defines.events.on_runtime_mod_setting_changed, function(e)
  if not e.player_index then return end -- our own write from script
  if e.setting:sub(1, 3) ~= "bs-" then return end
  ensure_storage()
  local name = e.setting:sub(4)

  if name == "reset" then
    if get("reset") then reset() end -- reset deliberately wins over other edits
    return
  elseif name:find("^evolution%-") or name:find("^expansion%-") then
    apply_map_key(name)
  else
    for _, p in pairs(planets()) do
      if name == p .. "-peaceful" then
        apply_peaceful(p)
      elseif name == p .. "-base-frequency" then
        apply_bases(p, "frequency")
      elseif name == p .. "-base-size" then
        apply_bases(p, "size")
      end
    end
  end
  request_sync() -- show what the map actually has, once all edits are applied
end)

-- A planet is created on first visit: record its own values, apply anything
-- set while it was unvisited, then show its real values in the fields.
script.on_event(defines.events.on_surface_created, function(e)
  ensure_storage()
  local surface = game.surfaces[e.surface_index]
  for _, p in pairs(planets()) do
    if surface.name == p then
      snapshot_planet(p)
      apply_peaceful(p)
      apply_bases(p, nil)
      sync_planet_fields(p)
      return
    end
  end
end)

---------------------------------------------------------------------------
-- /biters
---------------------------------------------------------------------------

commands.add_command("biters", "Show current enemy settings (Biter Settings mod).", function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  local function out(msg)
    if player then
      player.print(msg)
    else
      rcon.print(msg) -- RCON caller
      print(msg)      -- server console / stdout
    end
  end

  local enemy = game.forces.enemy
  for _, s in pairs(game.surfaces) do
    if not s.platform then
      local line = string.format("%s: evolution %.2f%%, peaceful %s",
        s.name, enemy.get_evolution_factor(s) * 100, s.peaceful_mode and "on" or "off")
      local v = read_planet(s.name, s)
      if v.frequency then
        line = line .. string.format(", new nests %.0f%% frequency / %.0f%% size",
          v.frequency * 100, v.size * 100)
      end
      out(line)
    end
  end

  local evo = game.map_settings.enemy_evolution
  out(string.format("Evolution: %s | time %.4g | destroy %.4g | pollution %.4g",
    evo.enabled and "on" or "off",
    evo.time_factor * SCALE.time_factor,
    evo.destroy_factor * SCALE.destroy_factor,
    evo.pollution_factor * SCALE.pollution_factor))

  local exp = game.map_settings.enemy_expansion
  out(string.format("Expansion: %s | distance %d | group %d-%d | cooldown %.1f-%.1f min",
    exp.enabled and "on" or "off", exp.max_expansion_distance,
    exp.settler_group_min_size, exp.settler_group_max_size,
    exp.min_expansion_cooldown / TICKS_PER_MINUTE, exp.max_expansion_cooldown / TICKS_PER_MINUTE))
end)
