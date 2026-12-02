-- Route length: one difficulty lever scales the travel length of every space
-- connection (prototypes/difficulty/route_length.lua). Danger levels, freight
-- classes and route icons keep reading the length the route had before the
-- scaling, so the setting changes travel time only.
--
-- The base lengths are kept in a mod-data prototype, so the data stage and the
-- control stage read the same numbers. A route that is not listed there was
-- not scaled: its own length is its base length.
local presets=require("lib.difficulty.presets")
local M={}

M.SETTING="razi-route-length"
M.MOD_DATA="razi-route-base-lengths"
M.steps={short=.5,reduced=.75,standard=1,long=1.25,extended=1.5}
-- Moons, portals and stations of 1,000 km or less keep their length.
M.FIXED_UP_TO=1000

function M.multiplier()
  local value=presets.effective(M.SETTING,"standard")
  return M.steps[value] or 1
end

local runtime_bases
local function bases()
  ---@diagnostic disable-next-line: undefined-global
  local raw=data and data.raw
  if raw then
    local entry=(raw["mod-data"] or {})[M.MOD_DATA]
    return entry and entry.data or {}
  end
  if runtime_bases then return runtime_bases end
  local entry=prototypes and prototypes.mod_data
    and prototypes.mod_data[M.MOD_DATA]
  runtime_bases=entry and entry.data or {}
  return runtime_bases
end

-- The length of a route before the scaling, in km, or nil without a length.
-- Takes a prototype table, a runtime LuaSpaceConnectionPrototype or a table
-- with name and length.
function M.base_length(route)
  local kind=type(route)
  if kind~="table" and kind~="userdata" then return nil end
  local name=route.name
  local base=type(name)=="string" and bases()[name]
  if type(base)=="number" then return base end
  return type(route.length)=="number" and route.length or nil
end

return M
