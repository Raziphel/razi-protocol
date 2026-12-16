---@diagnostic disable: inject-field, assign-type-mismatch
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then
		error(message, 2)
	end
end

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

local function same_value(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not same_value(value, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local aperture_recipe_names = require("prototypes.fixes.usnr.aperture_recipe_names")

local function generated(name)
	return {"recipe-name.usnr_aperture_control_generated", {"?", {"item-name." .. name}, name}}
end

local function generated_description(name)
	return {"recipe-description.usnr_aperture_control_generated", {"?", {"item-name." .. name}, name}}
end

local function fresh(with_mod, with_recipes)
	logs = {}
	local raw = {}
	if with_recipes ~= false then
		raw.recipe = {}
	end
	rawset(_G, "data", {raw = raw})
	local active_mods = {usnr = "0.0.8"}
	if with_mod == false then
		active_mods = {}
	end
	rawset(_G, "mods", active_mods)
	rawset(_G, "defines", {prototypes = {
		item = {
			item = true,
			["item-with-entity-data"] = true,
		},
		entity = {turret = true},
		equipment = {},
	}})
	return raw
end

local raw = fresh()
raw["item-with-entity-data"] = {
	laser = {name = "laser", place_result = "laser-turret"},
}
raw.turret = { ["laser-turret"] = {name = "laser-turret", localised_name = {"entity-name.laser-turret"}} }
raw.item = {
	barrel = {name = "barrel", localised_name = {"item-name.barrel", {"Nested"}}},
	wrong_category = {name = "wrong_category"},
	multi = {name = "multi"},
	string = {name = "string"},
	extra = {name = "extra"},
}
local name_template = generated("laser")
local description_template = generated_description("laser")
raw.recipe.usnr_aperture_control_laser = {
	category = "usnr_aperture_control_category",
	localised_name = name_template,
	localised_description = description_template,
}
local barrel_name = {"recipe-name.usnr_aperture_control_generated", table.deepcopy(raw.item.barrel.localised_name)}
local barrel_description = {"recipe-description.usnr_aperture_control_generated", table.deepcopy(raw.item.barrel.localised_name)}
raw.recipe.usnr_aperture_control_barrel = {
	category = "usnr_aperture_control_category",
	localised_name = barrel_name,
	localised_description = barrel_description,
}
local wrong_category = generated("wrong_category")
raw.recipe.usnr_aperture_control_wrong_category = {
	category = "crafting",
	localised_name = wrong_category,
	localised_description = generated_description("wrong_category"),
}
local categories_recipe = {
	categories = {"crafting", "usnr_aperture_control_category"},
	localised_name = generated("multi"),
	localised_description = generated_description("multi"),
}
raw.recipe.usnr_aperture_control_multi = categories_recipe
local removed_name = generated("removed")
raw.recipe.usnr_aperture_control_removed = {
	category = "usnr_aperture_control_category",
	localised_name = removed_name,
	localised_description = generated_description("removed"),
}
local string_name = {"recipe-name.usnr_aperture_control_generated", "string"}
raw.recipe.usnr_aperture_control_string = {
	category = "usnr_aperture_control_category",
	localised_name = string_name,
}
local extra_name = generated("extra")
extra_name[2][4] = "unexpected"
raw.recipe.usnr_aperture_control_extra = {
	category = "usnr_aperture_control_category",
	localised_name = extra_name,
}

aperture_recipe_names.data_final_fixes()

local laser = raw.recipe.usnr_aperture_control_laser
check(laser.localised_name[1] == "recipe-name.usnr_aperture_control_generated"
	and same_value(laser.localised_name[2], {"?", {"item-name.laser"}, {"entity-name.laser-turret"}, "laser"}),
	"An item-with-entity-data recipe should show the placed entity name")
check(laser.localised_description[1] == "recipe-description.usnr_aperture_control_generated"
	and same_value(laser.localised_description[2], {"?", {"item-name.laser"}, {"entity-name.laser-turret"}, "laser"}),
	"The recipe description should show the same item name")
check(laser.localised_name[2] ~= laser.localised_description[2], "The recipe name and description need separate localized strings")
check(laser.localised_name[2][2] ~= laser.localised_description[2][2], "Nested item-name strings need separate copies too")
check(raw.recipe.usnr_aperture_control_barrel.localised_name == barrel_name
	and raw.recipe.usnr_aperture_control_barrel.localised_description == barrel_description,
	"An item whose own localised name was already copied by USNR should stay untouched")
check(raw.recipe.usnr_aperture_control_wrong_category.localised_name == wrong_category,
	"A recipe in another category should stay untouched")
check(categories_recipe.localised_name[1] == "recipe-name.usnr_aperture_control_generated"
	and same_value(categories_recipe.localised_name[2], {"?", {"item-name.multi"}, "multi"}),
	"A target category listed in categories should be recognized")
check(categories_recipe.localised_description[1] == "recipe-description.usnr_aperture_control_generated"
	and same_value(categories_recipe.localised_description[2], {"?", {"item-name.multi"}, "multi"}),
	"A target category in categories should update the description too")
check(raw.recipe.usnr_aperture_control_removed.localised_name == removed_name,
	"A recipe whose item was removed should stay untouched")
check(raw.recipe.usnr_aperture_control_string.localised_name == string_name,
	"A string parameter with the same id should stay untouched")
check(raw.recipe.usnr_aperture_control_extra.localised_name == extra_name,
	"A parameter with an extra element should stay untouched")
check(#logs == 1 and logs[1] == "razi-protocol: usnr: 2 aperture control recipes show the names of their items",
	"Changed aperture recipes should be logged once; got " .. #logs .. " logs: " .. table.concat(logs, " | "))

raw = fresh(false)
raw.item = {missing = {name = "missing"}}
raw.recipe.usnr_aperture_control_missing = {
	category = "usnr_aperture_control_category",
	localised_name = generated("missing"),
	localised_description = generated_description("missing"),
}
local missing_name = raw.recipe.usnr_aperture_control_missing.localised_name
aperture_recipe_names.data_final_fixes()
check(raw.recipe.usnr_aperture_control_missing.localised_name == missing_name and #logs == 0,
	"Without USNR the pass should leave recipes untouched and not log")

fresh(true, false)
aperture_recipe_names.data_final_fixes()
check(#logs == 0, "A missing recipe table should be a quiet no-op")

print("test_usnr_aperture_recipe_names: ok")
