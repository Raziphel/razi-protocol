---@diagnostic disable: inject-field, assign-type-mismatch
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

-- Factorio's table.deepcopy
if not table.deepcopy then
	local function deepcopy(value)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, entry in pairs(value) do
			copy[key] = deepcopy(entry)
		end
		return copy
	end
	table.deepcopy = deepcopy -- luacheck: ignore 122
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local fix = require("prototypes.fixes.crushing-industry.crusher_2_name")

local function muluna_name()
	return {"", {"item-name.crusher"}, " 2"}
end

local function building_name()
	return {"entity-name.space-crusher-n", "2"}
end

local function is_building_name(name)
	return type(name) == "table" and name[1] == "entity-name.space-crusher-n" and name[2] == "2" and #name == 2
end

local function is_muluna_name(name)
	return type(name) == "table" and name[1] == "" and type(name[2]) == "table" and name[2][1] == "item-name.crusher"
		and name[3] == " 2" and #name == 3
end

-- options: building = name of the building (nil: no building), item = name of the item (false: no item)
local function world(options)
	logs = {}
	local shared = muluna_name()
	local raw = {
		item = {
			["bioluminescent-crusher-2"] = {name = "bioluminescent-crusher-2", localised_name = shared},
			crusher = {name = "crusher"},
		},
		recipe = {
			["crusher-2"] = {name = "crusher-2", localised_name = muluna_name()},
			["bioluminescent-crusher-2"] = {name = "bioluminescent-crusher-2",
				localised_name = {"recipe-name.bioinfuse-item", shared}},
			["crusher-2-recycling"] = {name = "crusher-2-recycling", localised_name = {"recipe-name.recycling", shared}},
			["crusher-recycling"] = {name = "crusher-recycling",
				localised_name = {"recipe-name.recycling", {"item-name.crusher"}}},
		},
		["assembling-machine"] = {
			["bioluminescent-crusher-2"] = {name = "bioluminescent-crusher-2",
				localised_name = {"entity-name.bioluminescent-entity", muluna_name()}},
		},
	}
	if options.building ~= nil then
		raw["assembling-machine"]["crusher-2"] = {name = "crusher-2", localised_name = options.building}
	end
	if options.item ~= false then
		raw.item["crusher-2"] = {name = "crusher-2", localised_name = options.item or muluna_name()}
	end
	rawset(_G, "data", {raw = raw})
	return raw
end

-- Crushing Industry renamed the building: the item, the recipe and every copy of their name follow it.
local raw = world({building = building_name()})
local building = raw["assembling-machine"]["crusher-2"]
local bio_item_name = raw.item["bioluminescent-crusher-2"].localised_name
fix.data_final_fixes()
check(is_building_name(raw.item["crusher-2"].localised_name), "The item should take the building's name")
check(is_building_name(raw.recipe["crusher-2"].localised_name), "The recipe should take the building's name")
check(is_building_name(raw.item["bioluminescent-crusher-2"].localised_name), "The bioluminescent item should follow")
local bio_building = raw["assembling-machine"]["bioluminescent-crusher-2"].localised_name
check(bio_building[1] == "entity-name.bioluminescent-entity" and is_building_name(bio_building[2]),
	"The bioluminescent building should keep its prefix and take the new name")
local bioinfuse = raw.recipe["bioluminescent-crusher-2"].localised_name
check(bioinfuse[1] == "recipe-name.bioinfuse-item" and is_building_name(bioinfuse[2]),
	"The bioinfusion recipe should take the new name")
local recycling = raw.recipe["crusher-2-recycling"].localised_name
check(recycling[1] == "recipe-name.recycling" and is_building_name(recycling[2]), "The recycling recipe should follow")
check(is_muluna_name(bio_item_name), "A name shared by several prototypes should be copied, not changed in place")
check(raw.item["crusher-2"].localised_name ~= raw.recipe["crusher-2"].localised_name
	and raw.item["crusher-2"].localised_name ~= building.localised_name, "Every new name should be its own table")
check(raw.recipe["crusher-recycling"].localised_name[2][1] == "item-name.crusher"
	and raw.item.crusher.localised_name == nil, "Other names should not change")
check(is_building_name(building.localised_name), "The building keeps its name")
check(#logs == 1 and logs[1]:find("6 names", 1, true), "The renames should be logged once")

-- Without Crushing Industry the building keeps Muluna's name, so nothing changes.
raw = world({building = muluna_name()})
fix.data_final_fixes()
check(is_muluna_name(raw.item["crusher-2"].localised_name) and is_muluna_name(raw.recipe["crusher-2"].localised_name)
	and is_muluna_name(raw["assembling-machine"]["bioluminescent-crusher-2"].localised_name[2]) and #logs == 0,
	"A building with Muluna's name should leave everything alone")

-- Without the building nothing changes either.
raw = world({})
fix.data_final_fixes()
check(is_muluna_name(raw.item["crusher-2"].localised_name) and #logs == 0, "No building means no change")

-- An item with a name of its own is left alone, the copies still follow the building.
local own = {"item-name.my-crusher"}
raw = world({building = building_name(), item = own})
fix.data_final_fixes()
check(raw.item["crusher-2"].localised_name == own, "An item with its own name should not change")
check(is_building_name(raw.item["bioluminescent-crusher-2"].localised_name), "The copies should still follow")

-- The author's release fixed the item and the recipe; the copies made before it still change.
raw = world({building = building_name(), item = building_name()})
raw.recipe["crusher-2"].localised_name = building_name()
fix.data_final_fixes()
check(is_building_name(raw.item["bioluminescent-crusher-2"].localised_name)
	and is_building_name(raw["assembling-machine"]["bioluminescent-crusher-2"].localised_name[2]),
	"The copies should follow the item fixed upstream")
check(#logs == 1 and logs[1]:find("4 names", 1, true), "Only the copies should be renamed")

-- A cycle in a foreign name stops at the depth the game reads.
raw = world({building = building_name()})
local loop = {"", "x"}
loop[3] = loop
raw.item.loop = {name = "loop", localised_name = loop}
fix.data_final_fixes()
check(raw.item.loop.localised_name == loop, "A cyclic name without the old name stays as it is")

-- Tenebris names its copy only while the copy's name equals the base's, so this pass has to run first.
raw = world({building = building_name(), item = building_name()})
raw["assembling-machine"]["bioluminescent-crusher-2"].bioluminescent = true
raw.item["crusher-2"].place_result = "crusher-2"
raw.item["bioluminescent-crusher-2"].place_result = "bioluminescent-crusher-2"
rawset(_G, "mods", {["tenebris-prime"] = "1.3.22"})
package.loaded["prototypes.fixes.tenebris-prime.bioluminescent_genders"] = {}
fix.data_final_fixes()
require("prototypes.fixes.tenebris-prime.bioluminescent_names").data_final_fixes()
local bio = raw.item["bioluminescent-crusher-2"].localised_name
check(bio[1] == "entity-name.bioluminescent-entity" and is_building_name(bio[2]),
	"The copy should get the bioluminescent prefix around the new name")
local source = assert(io.open("data-final-fixes.lua")):read("*a")
local fix_at = source:find('require("prototypes.fixes.crushing-industry.crusher_2_name")', 1, true)
local init_at = source:find('require("prototypes.fixes.init")', 1, true)
check(fix_at and init_at and fix_at < init_at, "data-final-fixes.lua should rename before the Tenebris pass")

print("test_crusher_2_name: ok")
