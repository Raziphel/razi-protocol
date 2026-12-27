local enemy_autoplace = require("prototypes.compatibility.common.enemy_autoplace")
local enemy_homes = require("prototypes.compatibility.common.enemy_homes")

if not enemy_autoplace.enabled() or not mods["Explosive_biters"] then
	return
end

local explosive_enemy_control = "hot_enemy_base"

local explosive_enemy_entities = {
	"explosive-biter-spawner",
	"small-explosive-worm-turret",
	"medium-explosive-worm-turret",
	"big-explosive-worm-turret",
	"behemoth-explosive-worm-turret",
	"leviathan-explosive-worm-turret",
	"mother-explosive-worm-turret"
}

local explosive_source_planets = {
	"nauvis",
	"vulcanus"
}

local explosive_enemy_autoplace = {
	["explosive-biter-spawner"] = "unit-spawner",
	["small-explosive-worm-turret"] = "turret",
	["medium-explosive-worm-turret"] = "turret",
	["big-explosive-worm-turret"] = "turret",
	["behemoth-explosive-worm-turret"] = "turret",
	["leviathan-explosive-worm-turret"] = "turret",
	["mother-explosive-worm-turret"] = "turret"
}

local explosive_planet_tiles = enemy_homes.tiles("explosive")

for entity_name, entity_type in pairs(explosive_enemy_autoplace) do
	enemy_autoplace.restrict_entity_to_tiles(entity_type, entity_name, explosive_planet_tiles)
end

for _, planet_name in pairs(explosive_source_planets) do
	enemy_autoplace.remove_entities_from_planet(planet_name, explosive_enemy_entities, explosive_enemy_control)
end

-- The mod also turns pollution on for Vulcanus (Explosive_biters_2.4.0/prototypes/enemy-autoplace.lua:154-157), where no
-- nest is left to absorb it. pollution-as-surface-property has copied the type to a surface property by now.
local vulcanus = data.raw.planet and data.raw.planet.vulcanus
if vulcanus and vulcanus.pollutant_type == "pollution" then
	vulcanus.pollutant_type = nil
	if vulcanus.surface_properties then
		vulcanus.surface_properties["pollutant-type"] = nil
	end
	log("razi-protocol: Vulcanus has no pollution again: the nests of Explosive Biters live elsewhere")
end

for _, planet_name in pairs(enemy_homes.planets("explosive")) do
	enemy_autoplace.add_entities_to_planet(planet_name, explosive_enemy_entities, explosive_enemy_control)
end
