package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function recipe(ingredients, results, maximum_productivity)
	local value = { ingredients = ingredients, results = results }
	if maximum_productivity ~= nil then value.maximum_productivity = maximum_productivity end
	return value
end

local function entry(name, amount)
	return { type = "item", name = name, amount = amount }
end

local function make_world(options)
	options = options or {}
	local recipes = {
		["ei-gear-to-plates"] = recipe({ entry("iron-gear-wheel", 2) }, { entry("iron-plate", 1) }),
		["ei-crushed-brick"] = recipe({ entry("stone-brick", 1) }, { entry("stone", 1) }),
		["ei-lube-destilation"] = recipe(
			{ entry("steam", 5), entry("lubricant", 20) },
			{ entry("heavy-oil", 15), entry("coal", 1) }),
		["ei-iron-stick-to-iron-parts"] = recipe({ { "iron-stick", 2 } }, { { "ei-iron-mechanical-parts", 1 } }),
		["ei-iron-mechanical-parts"] = recipe({ entry("iron-plate", 1) }, { entry("ei-iron-mechanical-parts", 2) }),
		["ei-copper-mechanical-parts"] = recipe({ entry("copper-plate", 1) }, { entry("ei-copper-mechanical-parts", 2) }),
		["ei-steel-mechanical-parts"] = recipe({ entry("steel-plate", 1) }, { entry("ei-steel-mechanical-parts", 2) }),
		["ei-molten-iron-mechanical-parts"] = recipe({ entry("ei-iron-mechanical-parts", 1) }, { entry("ei-molten-iron", 5) }),
		["ei-molten-copper-mechanical-parts"] = recipe({ entry("ei-copper-mechanical-parts", 1) }, { entry("ei-molten-copper", 5) }),
		["ei-molten-steel-mechanical-parts"] = recipe({ entry("ei-steel-mechanical-parts", 1) }, { entry("ei-molten-steel", 5) }),
		["ei-acidic-water-crushed-sulfur"] = recipe({ entry("ei-crushed-sulfur", 4) }, { entry("ei-acidic-water", 20) }),
		["ei-acidic-water-sulfur"] = recipe({ entry("ei-acidic-water", 10) }, { entry("sulfur", 1) }),
		["ei-bio-magnet"] = recipe({ entry("ei-bio-matter", 3) }, { entry("ei-magnet", 2) }),
		["ei-bio-electronic-parts"] = recipe({ entry("ei-bio-matter", 4) }, { entry("ei-electronic-parts", 5) }),
		["stone-bricks-stone-crushed"] = recipe({ entry("stone-brick", 1) }, { entry("stone", 1) }),
	}
	if options.changed_source then
		recipes["ei-gear-to-plates"] = recipe({ entry("iron-gear-wheel", 3) }, { entry("iron-plate", 1) }, 0.5)
	end
	local logs = {}
	rawset(_G, "data", { raw = { recipe = recipes } })
	rawset(_G, "mods", options.no_mod and {} or { ["exotic-space-industries-razi"] = "3.2.1" })
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	return { recipes = recipes, logs = logs }
end

local function amount(entries, name)
	for _, value in ipairs(entries or {}) do
		if (value.name or value[1]) == name then return value.amount or value[2] end
	end
end

local loops = require("prototypes.balance.exotic-space-industries-razi.loops")
local closed_recipes = {
	"ei-crushed-brick",
	"ei-copper-mechanical-parts",
	"ei-molten-copper-mechanical-parts",
	"ei-acidic-water-crushed-sulfur",
	"ei-acidic-water-sulfur",
	"ei-iron-mechanical-parts",
	"ei-steel-mechanical-parts",
	"ei-molten-iron-mechanical-parts",
	"ei-molten-steel-mechanical-parts",
	"ei-lube-destilation",
}
-- Capped from the closed level on; strict also takes more of the ingredient.
local two_level_recipes = {
	"ei-gear-to-plates",
	"ei-iron-stick-to-iron-parts",
}
local strict_recipes = {
	"ei-bio-magnet",
	"ei-bio-electronic-parts",
}

local closed = make_world()
loops.closed_data_final_fixes()
for _, name in ipairs(closed_recipes) do
	check(closed.recipes[name].maximum_productivity == 0, name .. " is closed at the base productivity")
end
for _, name in ipairs(two_level_recipes) do
	check(closed.recipes[name].maximum_productivity == 0, name .. " is closed at the base productivity")
end
for _, name in ipairs(strict_recipes) do
	check(closed.recipes[name].maximum_productivity == nil, name .. " stays open at the base productivity")
end
check(amount(closed.recipes["ei-crushed-brick"].ingredients, "stone-brick") == 5,
	"crushed brick requires five stone bricks")
check(amount(closed.recipes["ei-copper-mechanical-parts"].ingredients, "copper-plate") == 1,
	"the copper parts recipe amount is unchanged")
check(amount(closed.recipes["ei-gear-to-plates"].ingredients, "iron-gear-wheel") == 2,
	"gear-to-plates keeps its amounts at the closed level")
check(amount(closed.recipes["ei-iron-stick-to-iron-parts"].ingredients, "iron-stick") == 2,
	"mechanical parts from sticks keep their amounts at the closed level")
check(amount(closed.recipes["stone-bricks-stone-crushed"].ingredients, "stone-brick") == 1,
	"recipes from other mods are not changed")
check(amount(closed.recipes["ei-lube-destilation"].results, "heavy-oil") == 5,
	"lube distillation yields five heavy oil")
check(closed.recipes["ei-lube-destilation"].results[2].independent_probability == 0.5
	and closed.recipes["ei-lube-destilation"].results[2].amount == 1, "lube distillation yields coal every other time")
check(#closed.logs == 12, "each changed closed ESI recipe is logged once")

loops.closed_data_final_fixes()
check(#closed.logs == 12, "a second closed pass makes no changes")

local strict = make_world()
loops.data_final_fixes()
for _, name in ipairs(strict_recipes) do
	check(strict.recipes[name].maximum_productivity == 0, name .. " is closed at strict")
end
for _, name in ipairs(two_level_recipes) do
	check(strict.recipes[name].maximum_productivity == 0, name .. " is closed at strict")
end
for _, name in ipairs(closed_recipes) do
	check(strict.recipes[name].maximum_productivity == nil, name .. " is left to the closed pass")
end
check(amount(strict.recipes["ei-gear-to-plates"].ingredients, "iron-gear-wheel") == 4,
	"gear-to-plates requires four gear wheels")
check(amount(strict.recipes["ei-iron-stick-to-iron-parts"].ingredients, "iron-stick") == 4,
	"mechanical parts require four iron sticks")
check(#strict.logs == 4, "each changed strict ESI recipe is logged once")

loops.data_final_fixes()
check(#strict.logs == 4, "a second strict pass makes no changes")

-- The real order at strict: the closed pass first, then the strict one.
local both = make_world()
loops.closed_data_final_fixes()
loops.data_final_fixes()
check(both.recipes["ei-gear-to-plates"].maximum_productivity == 0, "gear-to-plates keeps its cap after both passes")
check(amount(both.recipes["ei-gear-to-plates"].ingredients, "iron-gear-wheel") == 4,
	"the strict pass still raises the gear cost after the closed one")
check(amount(both.recipes["ei-iron-stick-to-iron-parts"].ingredients, "iron-stick") == 4,
	"the strict pass still raises the stick cost after the closed one")

local changed_source = make_world({ changed_source = true })
loops.data_final_fixes()
check(amount(changed_source.recipes["ei-gear-to-plates"].ingredients, "iron-gear-wheel") == 3,
	"a recipe with a changed source amount is left alone")
check(changed_source.recipes["ei-gear-to-plates"].maximum_productivity == 0.5,
	"a changed source productivity limit is left alone")

local vanilla = make_world({ no_mod = true })
loops.closed_data_final_fixes()
loops.data_final_fixes()
check(amount(vanilla.recipes["ei-gear-to-plates"].ingredients, "iron-gear-wheel") == 2,
	"no ESI mod leaves recipe amounts unchanged")
check(vanilla.recipes["ei-gear-to-plates"].maximum_productivity == nil,
	"no ESI mod leaves productivity limits unchanged")
check(#vanilla.logs == 0, "no ESI mod emits no logs")

print("test_esi_loops: ok")
