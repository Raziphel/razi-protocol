---@diagnostic disable: need-check-nil, undefined-field, missing-fields, param-type-mismatch
-- Starting-area map settings for planet surfaces and newly created planets.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in pairs(value) do result[key] = copy(child) end
	return result
end

local catalog={
	["enemy-spawner"]={type="unit-spawner",autoplace_specification={force="enemy"}},
	["enemy-turret"]={type="turret",autoplace_specification={force="enemy"}},
	["neutral-turret"]={type="turret",autoplace_specification={force="neutral"}},
	["scripted-spawner"]={type="unit-spawner"}
}
local function surface(name, settings, fields)
	local stored = copy(settings)
	local writes = 0
	local object = {
		name = name,
		valid = fields.valid ~= false,
		planet = fields.planet,
		generate_with_lab_tiles = fields.generate_with_lab_tiles == true,
		entities = fields.entities or {},
		regenerations = 0
	}
	object.find_entities_filtered=function(filter)
		for _,entity_name in ipairs(filter.name) do
			check(catalog[entity_name],"Unknown entity name: "..entity_name)
		end
		local found={}
		for _,entity in ipairs(object.entities) do
			for _,entity_name in ipairs(filter.name) do
				if entity.name==entity_name and entity.force==filter.force and entity.valid then
					found[#found+1]=entity
				end
			end
		end
		return found
	end
	object.regenerate_entity=function(names)
		check(type(names)=="string" or type(names)=="table","Entity names must be first")
		for _,entity_name in ipairs(type(names)=="table" and names or {names}) do
			check(catalog[entity_name] and catalog[entity_name].autoplace_specification,
				"Invalid regeneration prototype: "..entity_name)
		end
		object.regenerations=object.regenerations+1
	end
	setmetatable(object, {
		__index = function(_, key)
			if key == "map_gen_settings" then return copy(stored) end
		end,
		__newindex = function(target, key, value)
			if key == "map_gen_settings" then
				check(type(value) == "table" and type(value.starting_area) == "number"
					and value.starting_area > 0, "Invalid map_gen_settings write")
				stored = copy(value)
				writes = writes + 1
			else
				rawset(target, key, value)
			end
		end
	})
	return object, function() return stored end, function() return writes end
end

local start_area = require("scripts.world.start_area")
local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
rawset(_G, "prototypes", {mod_data = {
	["razi-starting-area"] = {data = {starting_area = 2.55}}
},get_entity_filtered=function(filters)
	local found={}
	for name,prototype in pairs(catalog) do
		for _,filter in ipairs(filters) do
			if prototype.type==filter.type then found[name]=prototype end
		end
	end
	return found
	end
})
check(start_area.wanted() == 2.55, "The selected start area should come from mod-data")

local nauvis, nauvis_settings, nauvis_writes = surface("nauvis", {
	starting_area = 1,
	autoplace_controls = {iron = {frequency = 1}}
}, {planet = {name = "nauvis"}})
check(start_area.apply_surface(nauvis, 2.55), "A planet using the default start area should change")
check(nauvis_settings().starting_area == 2.55 and nauvis_writes() == 1,
	"The selected start area should be written to the surface")
check(nauvis_settings().autoplace_controls.iron.frequency == 1,
	"Writing the copied map settings should preserve other generation settings")
check(not start_area.apply_surface(nauvis, 2.55) and nauvis_writes() == 1,
	"An already changed surface should not be written again")

local curated, curated_settings, curated_writes = surface("curated", {starting_area = 1.65}, {planet = {}})
check(not start_area.apply_surface(curated, 2.55)
	and curated_settings().starting_area == 1.65 and curated_writes() == 0,
	"A player-selected start area should stay unchanged")

local invalid = surface("invalid", {starting_area = 1}, {planet = {}, valid = false})
local no_planet, _, no_planet_writes = surface("platform", {starting_area = 1}, {})
local lab, _, lab_writes = surface("lab", {starting_area = 1}, {planet = {}, generate_with_lab_tiles = true})
check(not start_area.apply_surface(invalid, 2.55), "An invalid surface should be skipped")
check(not start_area.apply_surface(no_planet, 2.55) and no_planet_writes() == 0,
	"A surface without a planet should be skipped")
check(not start_area.apply_surface(lab, 2.55) and lab_writes() == 0,
	"A lab-tile surface should be skipped")

local enemies={}
for _,name in ipairs({"enemy-spawner","enemy-turret","neutral-turret","scripted-spawner"}) do
	local force=name=="neutral-turret" and "neutral" or "enemy"
	local entity={name=name,force=force,valid=true}
	entity.destroy=function() entity.valid=false end
	enemies[#enemies+1]=entity
end
local init_planet, init_settings, init_writes = surface("init-planet", {starting_area = 1}, {planet = {},entities=enemies})
local init_curated, _, init_curated_writes = surface("init-curated", {starting_area = 1.65}, {planet = {}})
local init_lab, _, init_lab_writes = surface("init-lab", {starting_area = 1}, {planet = {}, generate_with_lab_tiles = true})
local init_platform, _, init_platform_writes = surface("init-platform", {starting_area = 1}, {})
rawset(_G, "game", {tick = 0, surfaces = {
	planet = init_planet,
	curated = init_curated,
	lab = init_lab,
	platform = init_platform
}})
start_area.on_init()
check(init_settings().starting_area == 2.55 and init_writes() == 1,
	"Init should update existing planet surfaces")
check(init_curated_writes() == 0 and init_lab_writes() == 0 and init_platform_writes() == 0,
	"Init should preserve selected settings and skip non-planet surfaces")
check(not enemies[1].valid and not enemies[2].valid and enemies[3].valid and enemies[4].valid
	and init_planet.regenerations==1,"Tick 0 should replace enemy autoplace entities only")

local late_entity={name="enemy-spawner",force="enemy",valid=true,destroy=function() end}
local late=surface("late",{starting_area=1},{planet={},entities={late_entity}})
rawset(_G,"game",{tick=1,surfaces={late=late}})
start_area.on_init()
check(late_entity.valid and late.regenerations==0,
	"A running save should update settings without touching enemies")

local created, created_settings, created_writes = surface("new-planet", {starting_area = 1}, {planet = {}})
created.regenerate_entity = function() error("A new surface has no generated chunks to regenerate") end
rawset(_G, "game", {tick = 0, surfaces = {[1] = created}})
check(start_area.on_surface_created({surface_index = 1}), "A new planet surface should be handled")
check(created_settings().starting_area == 2.55 and created_writes() == 1,
	"A new planet should use the selected start area")

rawset(_G, "prototypes", {mod_data = {}})
local absent, _, absent_writes = surface("no-data", {starting_area = 1}, {planet = {}})
rawset(_G, "game", {tick = 0, surfaces = {absent = absent}})
check(start_area.wanted() == nil, "Missing mod-data should mean no requested value")
start_area.on_init()
check(absent_writes() == 0, "Init without mod-data should not change surfaces")
check(#logs > 0 and logs[1] == "razi-protocol: start area 2.55 for new chunks of nauvis",
	"Surface changes should use the specified log prefix and message")

print("Starting area: planet filtering, saved settings and new surfaces passed")
