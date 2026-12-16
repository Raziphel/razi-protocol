local enemy_autoplace = require("prototypes.compatibility.common.enemy_autoplace")
local enemy_homes = require("prototypes.compatibility.common.enemy_homes")
local nest_names = require("lib.enemy_nest_names")

-- ArmouredBiters-2_1-update (the one Balack requires) is a 2.1 fork of Armoured Biters with the same prototype names;
-- with both installed the one that loads last owns them.
local armoured_biter_mods = {"ArmouredBiters", "ArmouredBiters-2_1-update"}

local function armoured_biters_installed()
	for _, mod_name in ipairs(armoured_biter_mods) do
		if mods[mod_name] then
			return true
		end
	end

	return false
end

local armoured_biter_units = {
	["small-armoured-biter"] = true,
	["medium-armoured-biter"] = true,
	["big-armoured-biter"] = true,
	["behemoth-armoured-biter"] = true,
	["leviathan-armoured-biter"] = true
}

local armoured_enemy_entities = nest_names.armoured

local function remove_armoured_units_from_spawner(spawner)
	if not spawner or not spawner.result_units then
		return false
	end

	local result_units = {}
	for _, result_unit in pairs(spawner.result_units) do
		if not armoured_biter_units[result_unit.unit or result_unit[1]] then
			table.insert(result_units, result_unit)
		end
	end

	local changed = #result_units ~= #spawner.result_units
	spawner.result_units = result_units
	return changed
end

local function log_change(message)
	if log then
		log("razi-protocol: " .. message)
	end
end

local function apply_balack_armoured_biters_override()
	if not mods["biological-machines-planet-balack"] then
		return
	end

	local nest_setting = settings
		and settings.startup
		and settings.startup["ab-enable-nest"]
	if not nest_setting then
		return
	end

	if nest_setting.value == true then
		local spawner = enemy_autoplace.entity_exists("unit-spawner", "armoured-biter-spawner")
		if spawner then
			local changed = spawner.autoplace ~= nil or spawner.hidden ~= true
			spawner.autoplace = nil
			spawner.hidden = true
			local corpse = data.raw.corpse and data.raw.corpse["armoured-biter-spawner-corpse"]
			if corpse then
				changed = changed or corpse.hidden ~= true
				corpse.hidden = true
			end
			if changed then
				log_change("Balack's ab-enable-nest override disabled the armoured biter nest while enemy routing is off")
			end
		end
	elseif nest_setting.value == false then
		if remove_armoured_units_from_spawner(enemy_autoplace.entity_exists("unit-spawner", "biter-spawner")) then
			log_change("Balack's ab-enable-nest override removed armoured biters from the vanilla spawner while enemy routing is off")
		end
	end
end

if not armoured_biters_installed() then
	return
end

if not enemy_autoplace.enabled() then
	apply_balack_armoured_biters_override()
	return
end

local function armoured_spawner_exists(entity_name)
	return enemy_autoplace.entity_exists("unit-spawner", entity_name)
end

local armoured_spawner = enemy_autoplace.entity_exists("unit-spawner", "armoured-biter-spawner")

-- Only move armoured units out of the normal nests when the mod really
-- defines a naturally placeable dedicated nest. With its nest setting off
-- they are meant to come out of the vanilla biter-spawner.
if enemy_autoplace.has_valid_autoplace(armoured_spawner) then
	remove_armoured_units_from_spawner(enemy_autoplace.entity_exists("unit-spawner", "biter-spawner"))
	armoured_spawner.autoplace.tile_restriction = enemy_homes.tiles("armoured")

	enemy_homes.claim("armoured", armoured_enemy_entities)
	for _, planet_name in pairs(enemy_homes.planets("armoured")) do
		enemy_autoplace.add_entities_to_planet(planet_name, armoured_enemy_entities, "enemy-base", armoured_spawner_exists)
	end
end
