---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field
-- 248k's ceramic and crushed stone and Skewer's graphite become the items of Vesta, Muluna and PlanetAthos in every
-- recipe, research trigger, mining result and spoil result; the retired items are hidden, and their furnace recipes
-- that the kept item already has (recycling, the 248k burner) are hidden instead of doubled.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local compat = require("prototypes.compatibility.common.merges.items")
local item_merges = {
	{ from = "el_ceramic", to = "ceramic" },
	{ from = "fi_crushed_stone", to = "stone-crushed" },
	{ from = "ske_graphite", to = "graphite" },
}

local function item(name, amount)
	return {type = "item", name = name, amount = amount or 1}
end

local function fluid(name, amount)
	return {type = "fluid", name = name, amount = amount or 10}
end

local function recipe(name, ingredients, results, extra)
	local prototype = {type = "recipe", name = name, ingredients = ingredients, results = results}
	for key, value in pairs(extra or {}) do
		prototype[key] = value
	end
	return prototype
end

local function world()
	logs = {}
	local raw = {
		item = {
			el_ceramic = {name = "el_ceramic"},
			ceramic = {name = "ceramic"},
			fi_crushed_stone = {name = "fi_crushed_stone"},
			["stone-crushed"] = {name = "stone-crushed"},
			ske_graphite = {name = "ske_graphite"},
			graphite = {name = "graphite"},
			stone = {name = "stone"},
			sand = {name = "sand"},
			el_ALK = {name = "el_ALK"},
			["spoiling-rock"] = {name = "spoiling-rock", spoil_result = "fi_crushed_stone"},
		},
		recipe = {
			el_ceramic = recipe("el_ceramic", {fluid("steam"), item("stone", 2)}, {item("el_ceramic")},
				{categories = {"crafting-with-fluid"}}),
			ceramic = recipe("ceramic", {fluid("steam", 5), item("sand", 2)}, {item("ceramic", 2), fluid("water", 2)},
				{categories = {"crafting-with-fluid", "metallurgy"}, main_product = "ceramic"}),
			el_ALK = recipe("el_ALK", {item("el_ceramic", 2), item("stone")}, {item("el_ALK")}),
			["el_ceramic-recycling"] = recipe("el_ceramic-recycling", {item("el_ceramic")}, {item("stone")},
				{categories = {"recycling"}, hidden = true}),
			["ceramic-recycling"] = recipe("ceramic-recycling", {item("ceramic")}, {item("sand")},
				{categories = {"recycling"}, hidden = true}),
			["fu_burn_el_ceramic_recipe"] = recipe("fu_burn_el_ceramic_recipe", {item("el_ceramic")}, {},
				{categories = {"fu_burner_category"}, hidden = true}),
			["fu_burn_ceramic_recipe"] = recipe("fu_burn_ceramic_recipe", {item("ceramic")}, {},
				{categories = {"fu_burner_category"}, hidden = true}),
			-- no burn recipe of the kept crushed stone: the retired one is renamed, not hidden
			["fu_burn_fi_crushed_stone_recipe"] = recipe("fu_burn_fi_crushed_stone_recipe", {item("fi_crushed_stone")}, {},
				{categories = {"fu_burner_category"}, hidden = true}),
			fi_crushed_stone = recipe("fi_crushed_stone", {item("stone")}, {item("fi_crushed_stone", 2)},
				{main_product = "fi_crushed_stone"}),
			-- an assembler recipe with one input stays even when the kept item has one too
			["el_ceramic_1"] = recipe("el_ceramic_1", {item("fi_crushed_stone", 3)}, {item("el_ceramic", 2)}),
			["stone-brick-from-crushed-stone"] = recipe("stone-brick-from-crushed-stone", {item("stone-crushed", 2)},
				{item("stone")}),
			ske_graphite = recipe("ske_graphite", {item("stone", 2)}, {item("ske_graphite", 2)}),
		},
		technology = {
			el_ceramic_tech = {name = "el_ceramic_tech", effects = {{type = "unlock-recipe", recipe = "el_ceramic"},
				{type = "unlock-recipe", recipe = "fu_burn_el_ceramic_recipe"}}},
			promethium_plate = {name = "promethium_plate", research_trigger = {type = "craft-item", item = "ske_graphite",
				count = 50}},
			["filtered-trigger"] = {name = "filtered-trigger", research_trigger = {type = "craft-item",
				item = {name = "el_ceramic"}}},
			starter = {name = "starter", effects = {{type = "give-item", item = "ske_graphite", count = 5}}},
		},
		furnace = {
			recycler = {name = "recycler", crafting_categories = {"recycling"}},
			fu_burner = {name = "fu_burner", crafting_categories = {"fu_burner_category"}},
		},
		["simple-entity"] = {
			["graphite-rock"] = {name = "graphite-rock", minable = {results = {item("ske_graphite", 3), item("stone")}}},
		},
		tile = {
			gravel = {name = "gravel", minable = {result = "fi_crushed_stone"}},
		},
		unit = {
			biter = {name = "biter", loot = {{item = "el_ceramic", probability = 0.5}}},
		},
	}
	rawset(_G, "data", {raw = raw})
	return raw
end

local function names(entries)
	local list = {}
	for _, entry in ipairs(entries) do
		list[#list + 1] = entry.name
	end
	return table.concat(list, ",")
end

local function unlocks(technology)
	local list = {}
	for _, effect in ipairs(technology.effects) do
		list[#list + 1] = effect.recipe or effect.item
	end
	return table.concat(list, ",")
end

local raw = world()
compat.data_final_fixes(item_merges)

-- Every chain takes the kept item.
check(names(raw.recipe.el_ceramic.results) == "ceramic", "248k's ceramic recipe makes Vesta's ceramic")
check(names(raw.recipe.el_ALK.ingredients) == "ceramic,stone", "248k's consumer takes Vesta's ceramic")
check(names(raw.recipe.ceramic.results) == "ceramic,water", "Vesta's recipe stays as it is")
check(names(raw.recipe.fi_crushed_stone.results) == "stone-crushed", "248k's crushing makes Muluna's crushed stone")
check(raw.recipe.fi_crushed_stone.main_product == "stone-crushed", "and names it as the main product")
check(names(raw.recipe["el_ceramic_1"].ingredients) == "stone-crushed", "248k's ceramic takes Muluna's crushed stone")
check(names(raw.recipe["el_ceramic_1"].results) == "ceramic", "and makes Vesta's ceramic")
check(not raw.recipe["el_ceramic_1"].hidden, "an assembler recipe with one input is not a furnace duplicate")
check(names(raw.recipe.ske_graphite.results) == "graphite", "Skewer's recipe makes Athos's graphite")
check(raw.technology.promethium_plate.research_trigger.item == "graphite", "a research trigger follows")
check(raw.technology["filtered-trigger"].research_trigger.item.name == "ceramic", "a trigger with a filter table follows")
check(raw.technology.starter.effects[1].item == "graphite", "a give-item effect follows")
check(names(raw["simple-entity"]["graphite-rock"].minable.results) == "graphite,stone", "mining results follow")
check(raw.tile.gravel.minable.result == "stone-crushed", "a single mining result follows")
check(raw.unit.biter.loot[1].item == "ceramic", "loot follows")
check(raw.item["spoiling-rock"].spoil_result == "stone-crushed", "a spoil result follows")

-- The retired items are hidden; their furnace recipes the kept item already has are hidden, not doubled.
for _, name in ipairs({"el_ceramic", "fi_crushed_stone", "ske_graphite"}) do
	check(raw.item[name].hidden and raw.item[name].hidden_in_factoriopedia, name .. " is hidden")
end
for _, name in ipairs({"ceramic", "stone-crushed", "graphite"}) do
	check(not raw.item[name].hidden, name .. " stays visible")
end
for _, name in ipairs({"el_ceramic-recycling", "fu_burn_el_ceramic_recipe"}) do
	check(raw.recipe[name].hidden and raw.recipe[name].hidden_in_factoriopedia, name .. " is hidden")
	check(names(raw.recipe[name].ingredients) == "el_ceramic", name .. " is not turned into a second recipe of ceramic")
end
check(names(raw.recipe["fu_burn_fi_crushed_stone_recipe"].ingredients) == "stone-crushed",
	"a furnace recipe the kept item lacks is renamed")
check(unlocks(raw.technology.el_ceramic_tech) == "el_ceramic", "the hidden burn recipe is no longer unlocked")

check(#logs == 4, "every change is logged, got " .. #logs)

-- Without the kept item nothing is renamed or hidden.
raw = world()
raw.item.ceramic = nil
raw.item["stone-crushed"] = nil
raw.item.graphite = nil
compat.data_final_fixes(item_merges)
check(names(raw.recipe.el_ALK.ingredients) == "el_ceramic,stone", "nothing is renamed without both items")
check(not raw.item.el_ceramic.hidden and not raw.recipe["el_ceramic-recycling"].hidden_in_factoriopedia,
	"nothing is hidden without both items")
check(#logs == 0, "nothing is logged when nothing changes, got " .. #logs)

-- A pair whose retired item is already hidden by its own mod is left alone.
raw = world()
raw.item.ske_graphite.hidden = true
compat.data_final_fixes(item_merges)
check(names(raw.recipe.ske_graphite.results) == "ske_graphite", "an item its mod hides is not merged")
check(names(raw.recipe.el_ALK.ingredients) == "ceramic,stone", "the other pairs are merged")

print("shared items: ok")
