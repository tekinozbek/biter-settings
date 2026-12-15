-- All settings are map settings (runtime-global). When the mod is added to a
-- save, control.lua fills them with the map's real values, so the defaults
-- below are only placeholders.

local n = 0
local function setting(t)
  n = n + 1
  t.name = "bs-" .. t.name
  t.setting_type = "runtime-global"
  t.order = string.format("%03d", n)
  return t
end

local function bool(name, default)
  return setting { type = "bool-setting", name = name, default_value = default }
end

local function number(name, default, min, max)
  return setting { type = "double-setting", name = name, default_value = default,
                   minimum_value = min, maximum_value = max }
end

local function int(name, default, min, max)
  return setting { type = "int-setting", name = name, default_value = default,
                   minimum_value = min, maximum_value = max }
end

local function choice(name, default, values)
  return setting { type = "string-setting", name = name, default_value = default,
                   allowed_values = values }
end

local list = {
  bool("reset", false),

  -- Evolution (whole map). Same units as the map generator screen.
  bool("evolution-enabled", true),
  number("evolution-time", 40, 0, 1000000),       -- x 10^-7
  number("evolution-destroy", 200, 0, 1000000),   -- x 10^-5
  number("evolution-pollution", 9, 0, 1000000),   -- x 10^-7

  -- Expansion (whole map)
  bool("expansion-enabled", true),
  int("expansion-max-distance", 7, 1, 1000),
  int("expansion-min-group", 5, 1, 1000),
  int("expansion-max-group", 20, 1, 1000),
  number("expansion-min-cooldown", 4, 0, 100000), -- minutes
  number("expansion-max-cooldown", 60, 0, 100000),
}

-- Per-planet settings. -1 / "keep" = keep the planet's own value (used for
-- planets that haven't been visited yet).
local planets = { "nauvis" }
if mods["space-age"] then planets[#planets + 1] = "gleba" end

for _, p in ipairs(planets) do
  list[#list + 1] = choice(p .. "-peaceful", "keep", { "keep", "on", "off" })
  list[#list + 1] = number(p .. "-base-frequency", -1, -1, 100000) -- percent
  list[#list + 1] = number(p .. "-base-size", -1, -1, 100000)      -- percent
end

data:extend(list)
