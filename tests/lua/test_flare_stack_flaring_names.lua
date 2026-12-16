---@diagnostic disable: need-check-nil, undefined-field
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

local flaring_names = require("prototypes.fixes.flare_stack.flaring_names")

local function fresh(with_mod)
	logs = {}
	local raw = {fluid = {}, recipe = {}}
	rawset(_G, "data", {raw = raw})
	local active_mods = {["Flare Stack"] = "4.3.1"}
	if with_mod == false then
		active_mods = {}
	end
	rawset(_G, "mods", active_mods)
	return raw
end

local raw = fresh()
raw.fluid.water = {name = "water"}
raw.fluid.plasma = {name = "plasma", localised_name = {"fluid-name.plasma", {"Nested"}}}
raw.recipe["water-flaring"] = {localised_name = "water flaring"}
raw.recipe["plasma-flaring"] = {localised_name = "plasma flaring"}
local table_name = {"recipe-name.other", {"leave me"}}
raw.fluid.wrong_table = {name = "wrong_table"}
raw.recipe["wrong_table-flaring"] = {localised_name = table_name}
raw.fluid.wrong_string = {name = "wrong_string"}
raw.recipe["wrong_string-flaring"] = {localised_name = "renamed flaring"}
raw.fluid["no-recipe"] = {name = "no-recipe"}

flaring_names.data_final_fixes()

check(same_value(raw.recipe["water-flaring"].localised_name, {"recipe-name.razi-flaring", {"fluid-name.water"}}),
	"A generated water flaring recipe should use the translated template")
local plasma_name = raw.recipe["plasma-flaring"].localised_name
check(same_value(plasma_name, {"recipe-name.razi-flaring", {"fluid-name.plasma", {"Nested"}}}),
	"A flaring recipe should use the fluid's own localised name")
check(plasma_name[2] ~= raw.fluid.plasma.localised_name and plasma_name[2][2] ~= raw.fluid.plasma.localised_name[2],
	"The fluid's localised name should be deeply copied")
check(raw.recipe["wrong_table-flaring"].localised_name == table_name, "A recipe with another localized table should stay untouched")
check(raw.recipe["wrong_string-flaring"].localised_name == "renamed flaring", "A recipe with another string should stay untouched")
check(#logs == 1 and logs[1] == "razi-protocol: 2 flaring recipes of Flare Stack show the names of their fluids",
	"Changed flaring recipes should be logged once")

raw = fresh()
raw.fluid.water = {name = "water"}
raw.recipe["water-flaring"] = {localised_name = "already named"}
flaring_names.data_final_fixes()
check(#logs == 0, "The pass should not log when no recipe needs a change")

raw = fresh(false)
raw.fluid.water = {name = "water"}
raw.recipe["water-flaring"] = {localised_name = "water flaring"}
flaring_names.data_final_fixes()
check(raw.recipe["water-flaring"].localised_name == "water flaring" and #logs == 0,
	"Without Flare Stack the recipe and log should stay untouched")

print("test_flare_stack_flaring_names: ok")
