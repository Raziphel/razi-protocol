---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field
-- Shared materials become the item selected by Razi in every recipe and research trigger; recipes that need different
-- prices are replaced or reset, and an item's stack is raised to the largest partner's size.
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

local function extend(_, prototypes)
	for _, prototype in ipairs(prototypes) do
		data.raw[prototype.type] = data.raw[prototype.type] or {}
		data.raw[prototype.type][prototype.name] = prototype
	end
end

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
	rawset(_G, "data", {raw = raw, extend = extend})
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

-- Merging an item into one the recipe already uses combines duplicate item ingredients.
logs = {}
raw = world()
raw.item["steel-gear-wheel"] = {name = "steel-gear-wheel"}
raw.item["kr-steel-gear-wheel"] = {name = "kr-steel-gear-wheel"}
raw.recipe["heavy-gun-turret"] = recipe("heavy-gun-turret",
	{item("steel-gear-wheel", 25), item("kr-steel-gear-wheel", 20)},
	{item("heavy-gun-turret")})
raw.recipe["stats-turret"] = recipe("stats-turret",
	{
		{type = "item", name = "steel-gear-wheel", amount = 10, ignored_by_stats = 4},
		{type = "item", name = "kr-steel-gear-wheel", amount = 5, ignored_by_stats = 2},
	},
	{item("steel-gear-wheel", 1), item("kr-steel-gear-wheel", 2)})
compat.data_final_fixes({{from = "steel-gear-wheel", to = "kr-steel-gear-wheel"}})
check(#raw.recipe["heavy-gun-turret"].ingredients == 1
	and raw.recipe["heavy-gun-turret"].ingredients[1].name == "kr-steel-gear-wheel"
	and raw.recipe["heavy-gun-turret"].ingredients[1].amount == 45
	and raw.recipe["heavy-gun-turret"].ingredients[1].ignored_by_stats == nil,
	"duplicate item ingredients are summed into the first entry")
check(#raw.recipe["stats-turret"].ingredients == 1
	and raw.recipe["stats-turret"].ingredients[1].amount == 15
	and raw.recipe["stats-turret"].ingredients[1].ignored_by_stats == 6,
	"ignored_by_stats is summed when present")
check(#raw.recipe["stats-turret"].results == 2, "duplicate item results are left alone")
local merged_item_log = false
for _, line in ipairs(logs) do
	if line:find("heavy-gun-turret", 1, true) and line:find("kr-steel-gear-wheel", 1, true) then
		merged_item_log = true
	end
end
check(merged_item_log, "merging duplicate item ingredients is logged with recipe and item")

-- Exercise the planned ESI, 248k and steel gear decisions through the shared merge entry point.
local definitions = require("prototypes.compatibility.common.merges.definitions")
local merges = require("prototypes.compatibility.common.merges.init")

local function decision_record(decision, mod)
	if mod then
		return {when_mod = mod, decision = decision}
	end
	return decision
end

local function recipe_with_item(name, item_name)
	return recipe(name, {item(item_name)}, {item("test-product")})
end

logs = {}
rawset(_G, "mods", {
	["248k-Redux"] = "2.1.53",
	["bzzirconium"] = "2.1.14",
	["diesel_engine"] = "1.2.0",
	["exotic-space-industries-razi"] = "1.1.3",
})
rawset(_G, "data", {raw = {
	item = {
		["steel-gear-wheel"] = {name = "steel-gear-wheel", stack_size = 100},
		["kr-steel-gear-wheel"] = {name = "kr-steel-gear-wheel", stack_size = 100},
		["heavy-gun-turret"] = {name = "heavy-gun-turret"},
		["diesel-engine-unit"] = {name = "diesel-engine-unit"},
		el_ceramic = {name = "el_ceramic"},
		ceramic = {name = "ceramic", stack_size = 50},
		fi_crushed_stone = {name = "fi_crushed_stone"},
		["stone-crushed"] = {name = "stone-crushed"},
		["ei-sand"] = {name = "ei-sand", stack_size = 500},
		["kr-sand"] = {name = "kr-sand", stack_size = 200},
		["ei-glass"] = {name = "ei-glass", stack_size = 100},
		["kr-glass"] = {name = "kr-glass", stack_size = 100},
		["ei-ceramic"] = {name = "ei-ceramic", stack_size = 100},
		["ei-crushed-coal"] = {name = "ei-crushed-coal", stack_size = 100,
			icon = "__exotic-space-industries-graphics-1__/graphics/icons/crushed-coal.png", icon_size = 64},
		fi_crushed_coal = {name = "fi_crushed_coal", stack_size = 100,
			icon = "__248k-Redux__/graphics/icons/crushed-coal.png", icon_size = 64},
		["crushed-coal"] = {name = "crushed-coal", stack_size = 100,
			icon = "__base__/graphics/icons/coal.png", icon_size = 64},
		stone = {name = "stone"},
		coal = {name = "coal"},
		landfill = {name = "landfill"},
		["steel-plate"] = {name = "steel-plate"},
		["el_ALK"] = {name = "el_ALK"},
		["fi_rich_powder"] = {name = "fi_rich_powder"},
		["fi_empty_solution"] = {name = "fi_empty_solution"},
		["ei-insulated-pipe"] = {name = "ei-insulated-pipe"},
		["furnace-product"] = {name = "furnace-product"},
	},
	fluid = {
		["ei-molten-glass"] = {name = "ei-molten-glass"},
		["ei-ammonia-gas"] = {name = "ei-ammonia-gas"},
		["kr-ammonia"] = {name = "kr-ammonia"},
	},
	recipe = {
		["steel-gear-wheel"] = recipe("steel-gear-wheel", {item("steel-plate", 2)}, {item("steel-gear-wheel")}),
		["kr-steel-gear-wheel"] = recipe("kr-steel-gear-wheel", {item("steel-plate")}, {item("kr-steel-gear-wheel")}),
		["heavy-gun-turret"] = recipe("heavy-gun-turret", {item("steel-gear-wheel", 25)}, {item("heavy-gun-turret")}),
		["diesel-engine-unit"] = recipe("diesel-engine-unit", {item("steel-gear-wheel", 2)}, {item("diesel-engine-unit")}),
		el_ALK = recipe("el_ALK", {item("el_ceramic", 2), item("stone")}, {item("el_ALK")}),
		el_ceramic = recipe("el_ceramic", {item("stone")}, {item("el_ceramic")}),
		el_ceramic_1 = recipe("el_ceramic_1", {item("fi_crushed_stone", 3)}, {item("el_ceramic", 2)}),
		fi_ceramic = recipe("fi_ceramic", {item("fi_crushed_stone", 3)}, {item("el_ceramic", 2)}),
		fi_crushed_stone = recipe("fi_crushed_stone", {item("stone")}, {item("fi_crushed_stone", 2)}),
		fi_rich_powder = recipe("fi_rich_powder", {item("fi_crushed_coal", 10)},
			{item("fi_crushed_coal", 7), item("fi_rich_powder", 3), item("fi_empty_solution")}),
		["ei-sand"] = recipe("ei-sand", {item("stone")}, {item("ei-sand", 2)}),
		["ei-energy-crystal-washing"] = recipe_with_item("ei-energy-crystal-washing", "ei-sand"),
		["ei-sand-faulty-semiconductor"] = recipe_with_item("ei-sand-faulty-semiconductor", "ei-sand"),
		["ei-uranium-hexafluorite"] = recipe_with_item("ei-uranium-hexafluorite", "ei-sand"),
		["ei-water"] = recipe("ei-water", {fluid("ei-concentrated-morphium", 100)},
			{item("ei-sand"), item("ei-crushed-coal"), fluid("water", 50)}),
		["ei-ceramic"] = recipe("ei-ceramic", {item("ei-sand", 2), fluid("steam", 15)}, {item("ei-ceramic")}),
		["ei-ceramic-steam-assembler"] = recipe("ei-ceramic-steam-assembler",
			{item("ei-sand", 2), fluid("steam", 15)}, {item("ei-ceramic")}),
		["ei-ceramic-water"] = recipe("ei-ceramic-water", {item("ei-sand"), fluid("water", 15)}, {item("ei-ceramic")}),
		["ei-cryodust"] = recipe_with_item("ei-cryodust", "ei-sand"),
		["ei-molten-glass"] = recipe("ei-molten-glass", {item("ei-sand")}, {fluid("ei-molten-glass", 10)}),
		["ei-ammonia"] = recipe("ei-ammonia", {fluid("ei-hydrogen-gas", 30), fluid("ei-nitrogen-gas", 20)},
			{fluid("ei-ammonia-gas", 20)}),
		["ei-hydrogen"] = recipe("ei-hydrogen", {item("ei-hydrogen-source")}, {fluid("ei-hydrogen-gas", 10)}),
		["kr-ammonia"] = recipe("kr-ammonia", {fluid("kr-hydrogen", 50), fluid("nitrogen", 50)},
			{fluid("kr-ammonia", 50)}),
		["ei-oxygen-difluoride"] = recipe_with_item("ei-oxygen-difluoride", "ei-sand"),
		["ei-semiconductor"] = recipe_with_item("ei-semiconductor", "ei-sand"),
		["ei-glass"] = recipe("ei-glass", {item("ei-sand")}, {item("ei-glass")}),
		["ei-landfill-sand"] = recipe("ei-landfill-sand", {item("ei-sand", 50)},
			{{type = "item", name = "landfill", amount = 2, always_fresh = true}}),
		["ei-cast-glass"] = recipe("ei-cast-glass", {fluid("ei-molten-glass", 5)},
			{{type = "item", name = "ei-glass", amount = 1, always_fresh = true}}),
		["ei-bio-chamber"] = recipe_with_item("ei-bio-chamber", "ei-glass"),
		["ei-cavity"] = recipe_with_item("ei-cavity", "ei-glass"),
		["ei-emtpy-cryo-container"] = recipe("ei-emtpy-cryo-container",
			{item("ei-glass"), item("ei-ceramic")}, {item("test-product")}),
		["ei-module-base"] = recipe_with_item("ei-module-base", "ei-glass"),
		["ei-battery-lithium"] = recipe_with_item("ei-battery-lithium", "ei-ceramic"),
		["ei-charged-grenade"] = recipe_with_item("ei-charged-grenade", "ei-ceramic"),
		["ei-induction-matrix-basic-coil"] = recipe_with_item("ei-induction-matrix-basic-coil", "ei-ceramic"),
		["ei-induction-matrix-basic-solenoid"] = recipe_with_item("ei-induction-matrix-basic-solenoid", "ei-ceramic"),
		["ei-insulated-pipe"] = recipe("ei-insulated-pipe", {item("ei-ceramic"), item("ei-glass")},
			{item("ei-insulated-pipe")}),
		["ei-module-part"] = recipe_with_item("ei-module-part", "ei-ceramic"),
		["ei-plutonium-239-fuel"] = recipe_with_item("ei-plutonium-239-fuel", "ei-ceramic"),
		["ei-pre-circuit-board"] = recipe_with_item("ei-pre-circuit-board", "ei-ceramic"),
		["ei-thorium-232-fuel"] = recipe_with_item("ei-thorium-232-fuel", "ei-ceramic"),
		["ei-uranium-233-fuel"] = recipe_with_item("ei-uranium-233-fuel", "ei-ceramic"),
		["ei-uranium-235-fuel"] = recipe_with_item("ei-uranium-235-fuel", "ei-ceramic"),
		["ei-uranium-test-fuel"] = recipe_with_item("ei-uranium-test-fuel", "ei-ceramic"),
		["ei-crushed-coal"] = recipe("ei-crushed-coal", {item("coal")},
			{{type = "item", name = "ei-crushed-coal", amount = 2, always_fresh = true}}),
		["ei-bio-matter"] = recipe_with_item("ei-bio-matter", "ei-crushed-coal"),
		["ei-carbon"] = recipe_with_item("ei-carbon", "ei-crushed-coal"),
		["ei-cast-neodym-ingot"] = recipe_with_item("ei-cast-neodym-ingot", "ei-crushed-coal"),
		["ei-condensed-cryodust"] = recipe_with_item("ei-condensed-cryodust", "ei-crushed-coal"),
		fi_crushed_coal = recipe("fi_crushed_coal", {item("coal")}, {item("fi_crushed_coal", 2)}),
		fi_refinery_coal = recipe_with_item("fi_refinery_coal", "fi_crushed_coal"),
		fi_refinery_kerosene_coal = recipe_with_item("fi_refinery_kerosene_coal", "fi_crushed_coal"),
		fu_carbon_fiber = recipe_with_item("fu_carbon_fiber", "fi_crushed_coal"),
		["umr_interface_ei-crushed-coal_recipe"] = recipe_with_item("umr_interface_ei-crushed-coal_recipe", "ei-crushed-coal"),
		["umr_interface_crushed-coal_recipe"] = recipe_with_item("umr_interface_crushed-coal_recipe", "crushed-coal"),
		["kept-furnace"] = recipe("kept-furnace", {item("steel-gear-wheel")}, {item("furnace-product")},
			{category = "smelting"}),
		["set-furnace"] = recipe("set-furnace", {item("steel-gear-wheel")}, {item("furnace-product")},
			{category = "smelting"}),
		["kept-target-furnace"] = recipe("kept-target-furnace", {item("kr-steel-gear-wheel")}, {item("furnace-product")},
			{category = "smelting"}),
	},
	technology = {
		["steel-processing"] = {effects = {{type = "unlock-recipe", recipe = "steel-gear-wheel"},
			{type = "unlock-recipe", recipe = "kr-steel-gear-wheel"}}},
		["ei-glass"] = {effects = {{type = "unlock-recipe", recipe = "ei-glass"}}},
		["ei-ammonia"] = {effects = {{type = "unlock-recipe", recipe = "ei-ammonia"},
			{type = "unlock-recipe", recipe = "ei-hydrogen"}}},
		["kr-advanced-chemistry"] = {effects = {{type = "unlock-recipe", recipe = "kr-ammonia"}}},
		s1_sandceramicmesh = {research_trigger = {type = "craft-item", item = "kr-sand", count = 50}},
		["zirconia-processing"] = {research_trigger = {type = "craft-item", item = "kr-sand", count = 50}},
		["condensing-agricultural-tower"] = {research_trigger = {type = "craft-item", item = "kr-glass", count = 1}},
		["planetaris-compression"] = {research_trigger = {type = "craft-item", item = "kr-glass", count = 1}},
		ske_gas_giant_platform = {research_trigger = {type = "craft-item", item = "ceramic", count = 1}},
	},
	furnace = {
		smelter = {name = "smelter", crafting_categories = {"smelting"}},
	},
}, extend = extend})

local test_recipes = {
	["fi_rich_powder"] = decision_record("keep", "248k-Redux"),
	["ei-sand"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-energy-crystal-washing"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-sand-faulty-semiconductor"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-uranium-hexafluorite"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-water"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-ceramic"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-ceramic-steam-assembler"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-ceramic-water"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-cryodust"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-molten-glass"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-oxygen-difluoride"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-semiconductor"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-glass"] = decision_record({replace = "kr-glass"}, "exotic-space-industries-razi"),
	["ei-ammonia"] = decision_record({replace = "kr-ammonia"}, "exotic-space-industries-razi"),
	["ei-landfill-sand"] = decision_record({set = {
		from = {ingredients = {item("ei-sand", 50)}, results = {{type = "item", name = "landfill", amount = 2,
			always_fresh = true}}},
		to = {ingredients = {item("kr-sand", 50)}, results = {{type = "item", name = "landfill", amount = 1,
			always_fresh = true}}},
	}}, "exotic-space-industries-razi"),
	["ei-cast-glass"] = decision_record({set = {
		from = {ingredients = {fluid("ei-molten-glass", 5)}, results = {{type = "item", name = "ei-glass", amount = 1,
			always_fresh = true}}},
		to = {ingredients = {fluid("ei-molten-glass", 20)}, results = {{type = "item", name = "kr-glass", amount = 1,
			always_fresh = true}}},
	}}, "exotic-space-industries-razi"),
	["ei-bio-chamber"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-cavity"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-emtpy-cryo-container"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-module-base"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-battery-lithium"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-charged-grenade"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-induction-matrix-basic-coil"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-induction-matrix-basic-solenoid"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-insulated-pipe"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-module-part"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-plutonium-239-fuel"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-pre-circuit-board"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-thorium-232-fuel"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-uranium-233-fuel"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-uranium-235-fuel"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-uranium-test-fuel"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-crushed-coal"] = decision_record({set = {
		from = {ingredients = {item("coal")}, results = {{type = "item", name = "ei-crushed-coal", amount = 2,
			always_fresh = true}}},
		to = {ingredients = {item("coal", 2)}, results = {{type = "item", name = "crushed-coal", amount = 3,
			always_fresh = true}}},
	}}, "exotic-space-industries-razi"),
	["ei-bio-matter"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-carbon"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-cast-neodym-ingot"] = decision_record("keep", "exotic-space-industries-razi"),
	["ei-condensed-cryodust"] = decision_record("keep", "exotic-space-industries-razi"),
	fi_crushed_coal = decision_record({set = {
		from = {ingredients = {item("coal")}, results = {item("fi_crushed_coal", 2)}},
		to = {ingredients = {item("coal", 2)}, results = {item("crushed-coal", 3)}},
	}}, "248k-Redux"),
	fi_refinery_coal = decision_record("keep", "248k-Redux"),
	fi_refinery_kerosene_coal = decision_record("keep", "248k-Redux"),
	fu_carbon_fiber = decision_record("keep", "248k-Redux"),
}

local expected_items = {
	["ei-sand"] = "kr-sand",
	["ei-glass"] = "kr-glass",
	["ei-ceramic"] = "ceramic",
}
local defined_items = {}
for _, pair in ipairs(definitions.items) do
	defined_items[pair.from] = pair.to
end
for from, to in pairs(expected_items) do
	check(defined_items[from] == to, from .. " should be defined as " .. to)
end
local coal_chain
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" and chain.members[1].name == "crushed-coal" then coal_chain = chain end
end
check(coal_chain and coal_chain.members[2].name == "ei-crushed-coal"
	and coal_chain.members[3].name == "fi_crushed_coal",
	"crushed coal should use the reviewed ordered owner chain")
for name in pairs(test_recipes) do
	check(definitions.recipes[name] ~= nil, name .. " should have a merge decision")
end
test_recipes["steel-gear-wheel"] = decision_record({replace = "kr-steel-gear-wheel"})
test_recipes["heavy-gun-turret"] = decision_record("keep")
test_recipes["diesel-engine-unit"] = decision_record("keep", "diesel_engine")
test_recipes["kept-furnace"] = decision_record("keep")
test_recipes["set-furnace"] = decision_record({set = {
	from = {ingredients = {item("steel-gear-wheel")}, results = {item("furnace-product")}},
	to = {ingredients = {item("kr-steel-gear-wheel")}, results = {item("furnace-product")}},
}})

local original = {
	items = definitions.items,
	fluids = definitions.fluids,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
definitions.items = {
	{from = "steel-gear-wheel", to = "kr-steel-gear-wheel", target_mod = "Krastorio2", migration = "merged-esi-materials.json"},
	{from = "ei-sand", to = "kr-sand", target_mod = "Krastorio2", migration = "merged-esi-materials.json"},
	{from = "ei-glass", to = "kr-glass", target_mod = "Krastorio2", migration = "merged-esi-materials.json",
		unlocks = { ["ei-glass"] = {"kr-glass"} }},
	{from = "ei-ceramic", to = "ceramic", target_mod = "skewer_planet_vesta", migration = "merged-esi-materials.json",
		stack = "max"},
	{from = "ei-crushed-coal", to = "crushed-coal", target_mod = "crushing-industry", migration = "merged-esi-materials.json"},
	{from = "fi_crushed_coal", to = "crushed-coal", target_mod = "crushing-industry", migration = "merged-esi-materials.json"},
} --[[@as any]]
definitions.fluids = {}
definitions.fluids[1] = {from = "ei-ammonia-gas", to = "kr-ammonia", target_mod = "Krastorio2",
	migration = "merged-esi-chemistry.json", barrels = "drain",
	unlocks = { ["ei-ammonia"] = {"kr-ammonia"} }}
definitions.recipes = test_recipes
definitions.triggers = {
	s1_sandceramicmesh = "confirm",
	["zirconia-processing"] = decision_record("confirm", "bzzirconium"),
	["condensing-agricultural-tower"] = "confirm",
	["planetaris-compression"] = "confirm",
	ske_gas_giant_platform = "confirm",
}

raw = data.raw
merges.data_final_fixes()

check(raw.recipe["steel-gear-wheel"].enabled == false and raw.recipe["steel-gear-wheel"].hidden,
	"the duplicate steel gear recipe is replaced by K2's")
check(not raw.recipe["kept-furnace"].hidden
	and names(raw.recipe["kept-furnace"].ingredients) == "kr-steel-gear-wheel",
	"a furnace recipe with an explicit keep decision is renamed instead of hidden")
check(not raw.recipe["set-furnace"].hidden
	and names(raw.recipe["set-furnace"].ingredients) == "kr-steel-gear-wheel",
	"a furnace recipe with an explicit set decision is renamed instead of hidden")
check(names(raw.recipe["heavy-gun-turret"].ingredients) == "kr-steel-gear-wheel",
	"the heavy gun turret takes K2's steel gear")
check(names(raw.recipe["diesel-engine-unit"].ingredients) == "kr-steel-gear-wheel",
	"the optional diesel engine recipe takes K2's steel gear")
check(names(raw.recipe["ei-glass"].results) == "kr-glass" and raw.recipe["ei-glass"].hidden,
	"the ESI glass recipe is replaced and its result follows the item merge")
check(raw.recipe["ei-ammonia"].hidden == true and raw.recipe["ei-ammonia"].enabled == false,
	"the ESI ammonia recipe is replaced by K2's")
check(names(raw.recipe["ei-landfill-sand"].ingredients) == "kr-sand"
	and raw.recipe["ei-landfill-sand"].ingredients[1].amount == 50
	and raw.recipe["ei-landfill-sand"].results[1].amount == 1
	and raw.recipe["ei-landfill-sand"].results[1].always_fresh,
	"ESI's sand landfill recipe uses K2 sand and returns one fresh landfill")
check(raw.recipe["ei-cast-glass"].ingredients[1].amount == 20
	and names(raw.recipe["ei-cast-glass"].results) == "kr-glass"
	and raw.recipe["ei-cast-glass"].results[1].always_fresh,
	"ESI casting uses twenty molten glass and keeps the fresh result")
check(raw.recipe["ei-crushed-coal"].ingredients[1].amount == 2
	and names(raw.recipe["ei-crushed-coal"].results) == "crushed-coal"
	and raw.recipe["ei-crushed-coal"].results[1].amount == 3
	and raw.recipe["ei-crushed-coal"].results[1].always_fresh,
	"ESI crushed coal yields three fresh items from two coal")
check(raw.recipe.fi_crushed_coal.ingredients[1].amount == 2
	and names(raw.recipe.fi_crushed_coal.results) == "crushed-coal"
	and raw.recipe.fi_crushed_coal.results[1].amount == 3,
	"248k crushed coal yields three items from two coal")
check(names(raw.recipe["ei-ceramic-steam-assembler"].ingredients) == "kr-sand,steam"
	and names(raw.recipe["ei-ceramic-steam-assembler"].results) == "ceramic",
	"the shared ceramic recipe keeps its decision while both merged items follow their targets")
check(names(raw.recipe["ei-emtpy-cryo-container"].ingredients) == "kr-glass,ceramic",
	"a recipe shared by the glass and ceramic pairs is recorded once and follows both")
check(raw.item.ceramic.stack_size == 100, "ceramic takes the larger ESI stack")
check(raw.recipe["umr_interface_ei-crushed-coal_recipe"] == nil
	and raw.recipe["umr_interface_crushed-coal_recipe"], "the duplicate UMR recipe is removed")
check(unlocks(raw.technology["ei-glass"]) == "kr-glass", "ESI glass research unlocks K2 glass only")
check(unlocks(raw.technology["ei-ammonia"]) == "ei-hydrogen,kr-ammonia",
	"ESI ammonia research unlocks K2 ammonia and keeps ESI hydrogen")
check(unlocks(raw.technology["kr-advanced-chemistry"]) == "kr-ammonia",
	"K2 advanced chemistry keeps unlocking K2 ammonia")
for _, name in ipairs({"s1_sandceramicmesh", "zirconia-processing", "condensing-agricultural-tower",
	"planetaris-compression", "ske_gas_giant_platform"}) do
	check(raw.technology[name].research_trigger ~= nil, name .. " keeps its confirmed target-item trigger")
end
for _, line in ipairs(logs) do
	check(not line:find("warning: merge", 1, true), line)
end

definitions.items = original.items
definitions.fluids = original.fluids
definitions.recipes = original.recipes
definitions.triggers = original.triggers
rawset(_G, "mods", nil)

print("shared items: ok")
