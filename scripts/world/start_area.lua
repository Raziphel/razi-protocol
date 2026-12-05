-- The start area of the selected level. A default map preset may hold no settings and no prototype has a start area,
-- so the data stage puts the value in mod-data (prototypes/difficulty/razi_map_preset.lua, record_starting_area), only
-- when Razi's preset is the default of New Game and the level is not Normal. This writes it into each planet surface
-- that still has the default start area of 1. A start area of any other value is the player's choice and is kept.
-- The start area only moves enemies, and only in chunks made afterwards. A planet surface made later gets it when it is
-- created, before its first chunk. The map of a new game is made before on_init: a new game in Factorio 2.1.25 has
-- 196 Nauvis chunks (+-224 tiles) with their enemy bases at on_init. No player and no building exists yet, so at
-- on_init the enemy bases of a changed surface are placed again with the new start area.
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

-- The spawners and worms that the map generator places, and the units of the enemy force on the surface.
local ENEMY_TYPES = {"unit-spawner", "turret", "unit"}

local function enemy_prototypes()
	local names = {}
	local found = prototypes.get_entity_filtered({
		{filter = "type", type = {"unit-spawner", "turret"}},
		{filter = "autoplace", mode = "and"}
	})
	for name in pairs(found) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

local function place_enemies_again(surface, names)
	for _, entity in pairs(surface.find_entities_filtered({force = "enemy", type = ENEMY_TYPES})) do
		entity.destroy()
	end
	surface.regenerate_entity(names)
end

function M.on_init()
	local changed = M.apply()
	if #changed == 0 then
		return changed
	end
	local names = enemy_prototypes()
	if #names > 0 then
		for _, name in ipairs(changed) do
			place_enemies_again(game.surfaces[name], names)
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
