-- The start area of the selected level. A default map preset may hold no settings and no prototype has a start area,
-- so the data stage puts the value in mod-data (prototypes/difficulty/razi_map_preset.lua, record_starting_area), only
-- when Razi's preset is the default of New Game and the level is not Normal. This writes it into each planet surface
-- that still has the default start area of 1. A start area of any other value is the player's choice and is kept.
-- The start area only moves enemies, and only in chunks made afterwards: on_init runs before the first chunks, and a
-- planet surface made later gets it when it is created.
local M = {}

M.MOD_DATA = "razi-starting-area"

local function wanted()
	local entry = prototypes and prototypes.mod_data and prototypes.mod_data[M.MOD_DATA]
	local value = entry and entry.data and entry.data.starting_area
	if type(value) == "number" then
		return value
	end
	return nil
end

-- Returns true when the surface was changed.
local function apply_surface(surface, value)
	if not (value and surface and surface.valid and surface.planet) then
		return false
	end
	local settings = surface.map_gen_settings
	if settings.starting_area ~= 1 then
		return false
	end
	settings.starting_area = value
	surface.map_gen_settings = settings
	log("razi-protocol: start area " .. tostring(value) .. " for new chunks of " .. surface.name)
	return true
end

-- Returns the surface names that were changed.
function M.apply()
	local changed = {}
	local value = wanted()
	if not value then
		return changed
	end
	for _, surface in pairs(game.surfaces) do
		if apply_surface(surface, value) then
			changed[#changed + 1] = surface.name
		end
	end
	return changed
end

function M.on_surface_created(event)
	local value = wanted()
	if value then
		apply_surface(game.get_surface(event.surface_index), value)
	end
end

return M
