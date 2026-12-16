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

local burn_recipe_names = require("prototypes.fixes.248k-Redux.burn_recipe_names")

local function generated(name)
	return {"recipe-name.fu_burn_prefix", {"?", {"item-name." .. name}, {"entity-name." .. name}, name}}
end

local function fresh(with_mod)
	logs = {}
	local raw = {
		item = {},
		recipe = {},
		["assembling-machine"] = {},
	}
	rawset(_G, "data", {raw = raw})
	local active_mods = {["248k-Redux"] = "2.1.53"}
	if with_mod == false then
		active_mods = {}
	end
	rawset(_G, "mods", active_mods)
	rawset(_G, "defines", {prototypes = {entity = { ["assembling-machine"] = true }, equipment = {}}})
	return raw
end

local raw = fresh()
raw.item.machine = {name = "machine", place_result = "machine"}
raw["assembling-machine"].machine = {name = "machine", localised_name = {"entity-name.machine"}}
raw.item.barrel = {name = "barrel", localised_name = {"item-name.barrel", {"Nested"}}}
raw.item["no-recipe"] = {name = "no-recipe"}
raw.recipe.fu_burn_machine_recipe = {localised_name = generated("machine")}
raw.recipe.fu_burn_barrel_recipe = {localised_name = generated("barrel")}
local already_changed = {"recipe-name.fu_burn_prefix", {"?", {"item-name.changed"}, {"entity-name.machine"}, "machine"}}
raw.recipe.fu_burn_changed_recipe = {localised_name = already_changed}
local missing_item_name = generated("removed")
raw.recipe.fu_burn_removed_recipe = {localised_name = missing_item_name}
raw.item.string = {name = "string"}
local string_parameter = {"recipe-name.fu_burn_prefix", "string"}
raw.recipe.fu_burn_string_recipe = {localised_name = string_parameter}
raw.item.extra = {name = "extra"}
local extra_parameter = generated("extra")
extra_parameter[2][5] = "unexpected"
raw.recipe.fu_burn_extra_recipe = {localised_name = extra_parameter}
raw.item.short = {name = "short"}
local short_parameter = generated("short")
short_parameter[2][4] = nil
raw.recipe.fu_burn_short_recipe = {localised_name = short_parameter}

burn_recipe_names.data_final_fixes()

local machine_name = raw.recipe.fu_burn_machine_recipe.localised_name
check(machine_name[1] == "recipe-name.fu_burn_prefix" and same_value(machine_name[2],
	{"?", {"item-name.machine"}, {"entity-name.machine"}, "machine"}),
	"The machine burn recipe should show the placed entity name")
local barrel_name = raw.recipe.fu_burn_barrel_recipe.localised_name
check(same_value(barrel_name[2], raw.item.barrel.localised_name), "The barrel burn recipe should show its own item name")
check(barrel_name[2] ~= raw.item.barrel.localised_name and barrel_name[2][2] ~= raw.item.barrel.localised_name[2],
	"The barrel name should be deeply copied")
check(raw.recipe.fu_burn_changed_recipe.localised_name == already_changed, "A recipe with another generated name should be left alone")
check(raw.recipe.fu_burn_removed_recipe.localised_name == missing_item_name, "A recipe without its item should be left alone")
check(raw.recipe.fu_burn_string_recipe.localised_name == string_parameter,
	"A string parameter with the same id should stay untouched")
check(raw.recipe.fu_burn_extra_recipe.localised_name == extra_parameter,
	"A parameter with an extra element should stay untouched")
check(raw.recipe.fu_burn_short_recipe.localised_name == short_parameter,
	"A parameter missing an element should stay untouched")
check(#logs == 1 and logs[1] == "razi-protocol: 2 burning recipes of 248k show the names of their items",
	"The changed recipes should be logged once")

raw = fresh(false)
raw.item.machine = {name = "machine"}
raw.recipe.fu_burn_machine_recipe = {localised_name = generated("machine")}
burn_recipe_names.data_final_fixes()
check(same_value(raw.recipe.fu_burn_machine_recipe.localised_name, generated("machine")) and #logs == 0,
	"Without 248k the recipes and log should stay untouched")

raw = fresh()
raw.item.machine = {name = "machine"}
raw.recipe.fu_burn_machine_recipe = {localised_name = {"recipe-name.fu_burn_prefix", {"already replaced"}}}
burn_recipe_names.data_final_fixes()
check(#logs == 0, "The pass should not log when no recipe needs a change")

print("test_248k_burn_recipe_names: ok")
