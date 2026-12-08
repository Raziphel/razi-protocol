---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field, assign-type-mismatch
-- Runtime merge targets are selected by priority before sorting or applying any merge.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

rawset(_G, "log", function() end)
rawset(_G, "mods", {})

local merges = require("prototypes.compatibility.common.merges.init")
local definitions = require("prototypes.compatibility.common.merges.definitions")

local function extend(_, prototypes)
	for _, prototype in ipairs(prototypes) do
		data.raw[prototype.type] = data.raw[prototype.type] or {}
		data.raw[prototype.type][prototype.name] = prototype
	end
end

local function world(available)
	local raw = {item = {}, recipe = {}, technology = {}, furnace = {}}
	for name, present in pairs(available) do
		if present then
			raw.item[name] = {name = name}
		end
	end
	rawset(_G, "data", {raw = raw, extend = extend})
end

local priority_source = {items = {
	{from = "B", to = "A", target_mod = "first-owner", runtime = true},
	{from = "C", runtime = true, targets = {
		{to = "A", mod = "first-owner"},
		{to = "B", mod = "second-owner"},
	}},
}}

local function signature(active)
	local result = {}
	for _, pair in ipairs(active) do
		result[#result + 1] = pair.from .. "->" .. pair.to
	end
	return table.concat(result, ",")
end

for mask = 0, 7 do
	local available = {
		A = mask % 2 == 1,
		B = math.floor(mask / 2) % 2 == 1,
		C = math.floor(mask / 4) % 2 == 1,
	}
	world(available)
	local expected = {}
	if available.B and available.A then
		expected[#expected + 1] = "B->A"
	end
	if available.C then
		if available.A then
			expected[#expected + 1] = "C->A"
		elseif available.B then
			expected[#expected + 1] = "C->B"
		end
	end
	local active = merges.active(priority_source)
	check(signature(active) == table.concat(expected, ","), "wrong active targets for availability mask " .. mask)
	local reversed = {items = {priority_source.items[2], priority_source.items[1]}}
	check(signature(merges.active(reversed)) == signature(active),
		"pair definition order changed target selection for availability mask " .. mask)
	for _, pair in ipairs(active) do
		if pair.from == "C" then
			check(pair.target_mod == (available.A and "first-owner" or "second-owner"),
				"the selected target owner should be copied to the active pair")
		end
	end
end

world({A = false, B = true, C = true})
data.raw.item.A = {name = "A", hidden = true}
local hidden_first_target = merges.active(priority_source)
check(signature(hidden_first_target) == "C->B", "a hidden first target should fall through to the next target")
world({A = true, B = true, C = true})
data.raw.item.C.hidden = true
check(signature(merges.active(priority_source)) == "B->A", "a hidden source should not activate its pair")

world({A = true, B = true})
local ok, message = pcall(function()
	merges.active({items = {
		{from = "A", to = "B", target_mod = "owner-a", runtime = true},
		{from = "B", to = "A", target_mod = "owner-b", runtime = true},
	}})
end)
check(not ok and tostring(message):find("target is the source of another active pair", 1, true),
	"a selected target that is another active source should fail data loading")
ok, message = pcall(function()
	merges.active({items = {{from = "A", to = "A", target_mod = "owner-a", runtime = true}}})
end)
check(not ok and tostring(message):find("target matches its source", 1, true),
	"a self-targeting active pair should fail data loading")

local original = {
	items = definitions.items,
	fluids = definitions.fluids,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
definitions.items = {
	{from = "static-old", to = "static-new", target_mod = "owner", migration = "static.json"},
	{from = "runtime-old", runtime = true, targets = {
		{to = "runtime-new", mod = "first-owner"},
		{to = "runtime-fallback", mod = "fallback-owner"},
	}},
	{from = "runtime-no-target-recipe", to = "runtime-no-target", target_mod = "owner", runtime = true},
	{from = "runtime-no-source-recipe", to = "runtime-no-source", target_mod = "owner", runtime = true},
	{from = "inactive-old", runtime = true, targets = {{to = "not-loaded", mod = "owner"}}},
}
definitions.fluids = {}
definitions.recipes = {}
definitions.triggers = {}
local function item(name)
	return {type = "item", name = name, amount = 1}
end
local function recipe(name, ingredients, results)
	return {type = "recipe", name = name, ingredients = ingredients, results = results}
end
rawset(_G, "data", {raw = {
	item = {
		["runtime-old"] = {name = "runtime-old"}, ["runtime-new"] = {name = "runtime-new"},
		["runtime-no-target-recipe"] = {name = "runtime-no-target-recipe"},
		["runtime-no-target"] = {name = "runtime-no-target"},
		["runtime-no-source-recipe"] = {name = "runtime-no-source-recipe"},
		["runtime-no-source"] = {name = "runtime-no-source"},
		["static-old"] = {name = "static-old"}, ["static-new"] = {name = "static-new"},
		["inactive-old"] = {name = "inactive-old"},
		coal = {name = "coal"},
	},
	recipe = {
		["umr_interface_runtime-old_recipe"] = recipe("umr_interface_runtime-old_recipe",
			{item("runtime-old")}, {item("coal")}),
		["umr_interface_runtime-new_recipe"] = recipe("umr_interface_runtime-new_recipe",
			{item("runtime-new")}, {item("coal")}),
		["umr_interface_runtime-no-target-recipe_recipe"] = recipe("umr_interface_runtime-no-target-recipe_recipe",
			{item("runtime-no-target-recipe")}, {item("coal")}),
		["umr_interface_runtime-no-source_recipe"] = recipe("umr_interface_runtime-no-source_recipe",
			{item("runtime-no-source")}, {item("coal")}),
	},
	technology = {},
	furnace = {},
}, extend = extend})
merges.data_final_fixes()

local old_umr = data.raw.recipe["umr_interface_runtime-old_recipe"]
check(old_umr and old_umr.hidden and old_umr.enabled == false,
	"a runtime UMR recipe with a corresponding target should be disabled and hidden, not removed")
check(old_umr.ingredients[1].name == "runtime-old", "the old UMR recipe input should not be renamed")
local unmatched_umr = data.raw.recipe["umr_interface_runtime-no-target-recipe_recipe"]
check(unmatched_umr and not unmatched_umr.hidden and unmatched_umr.ingredients[1].name == "runtime-no-target-recipe",
	"a runtime UMR recipe without a target recipe should be left in place with its original input")
local mod_data = data.raw["mod-data"] and data.raw["mod-data"]["razi-merges"]
check(mod_data and #mod_data.data.runtime_pairs == 3, "razi-merges should publish only applied runtime pairs")
check(mod_data.data.runtime_pairs[1].from == "runtime-no-source-recipe"
	and mod_data.data.runtime_pairs[2].from == "runtime-no-target-recipe"
	and mod_data.data.runtime_pairs[3].from == "runtime-old",
	"runtime pairs should be sorted by source name")
check(mod_data.data.runtime_pairs[3].to == "runtime-new", "razi-merges should publish the selected target")

definitions.items = original.items
definitions.fluids = original.fluids
definitions.recipes = original.recipes
definitions.triggers = original.triggers

print("test_merges_targets: ok")
