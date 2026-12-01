local M = {}

local resources = require("lib.nauvis_resources")

local function remove_from_nauvis(resource_name, raw)
	local planet = raw.planet and raw.planet.nauvis
	local map_gen_settings = planet and planet.map_gen_settings
	if not map_gen_settings then
		return
	end

	local changed = false
	local controls = map_gen_settings.autoplace_controls
	if controls and controls[resource_name] ~= nil then
		controls[resource_name] = nil
		changed = true
	end

	local entity_settings = map_gen_settings.autoplace_settings
		and map_gen_settings.autoplace_settings.entity
		and map_gen_settings.autoplace_settings.entity.settings
	if entity_settings and entity_settings[resource_name] ~= nil then
		entity_settings[resource_name] = nil
		changed = true
	end

	if changed and log then
		log("razi-protocol: nauvis resources: removed " .. resource_name .. " from Nauvis")
	end
end

local function add_to_planet(resource_name, planet_name, raw)
	local planet = raw.planet and raw.planet[planet_name]
	if not planet or not (raw["autoplace-control"] and raw["autoplace-control"][resource_name]) then
		return
	end

	-- Add empty planet overrides while keeping K2's source resource placement formula intact (Krastorio2/prototypes/updates/set-new-resource-autoplace.lua:19-22).
	local map_gen_settings = planet.map_gen_settings
	if not map_gen_settings then
		map_gen_settings = {}
		planet.map_gen_settings = map_gen_settings
	end

	local controls = map_gen_settings.autoplace_controls
	if not controls then
		controls = {}
		map_gen_settings.autoplace_controls = controls
	end
	local autoplace_settings = map_gen_settings.autoplace_settings
	if not autoplace_settings then
		autoplace_settings = {}
		map_gen_settings.autoplace_settings = autoplace_settings
	end
	local entity_settings = autoplace_settings.entity
	if not entity_settings then
		entity_settings = {}
		autoplace_settings.entity = entity_settings
	end
	local entity_entries = entity_settings.settings
	if not entity_entries then
		entity_entries = {}
		entity_settings.settings = entity_entries
	end

	local changed = false
	if controls[resource_name] == nil then
		controls[resource_name] = {}
		changed = true
	end
	if entity_entries[resource_name] == nil then
		entity_entries[resource_name] = {}
		changed = true
	end
	if changed and log then
		log("razi-protocol: nauvis resources: added " .. resource_name .. " to " .. planet_name)
	end
end

function M.data_final_fixes()
	local raw = data and data.raw or {}
	local active_mods = mods or {}
	local resource_prototypes = raw.resource or {}
	local recipes = raw.recipe or {}

	for _, entry in ipairs(resources.moved) do
		if resources.is_moved(entry, active_mods, resource_prototypes, recipes) then
			remove_from_nauvis(entry.name, raw)
			if entry.to then
				add_to_planet(entry.name, entry.to, raw)
			end
		end
	end
end

return M
