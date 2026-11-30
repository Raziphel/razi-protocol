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
local world = make_world()
local recipes = world.recipes
loops.data_final_fixes()

check(amount(recipes["ei-gear-to-plates"].ingredients, "iron-gear-wheel") == 4,
	"gear-to-plates requires four gear wheels")
check(amount(recipes["ei-crushed-brick"].ingredients, "stone-brick") == 5,
	"crushed brick requires five stone bricks")
check(amount(recipes["ei-lube-destilation"].results, "heavy-oil") == 5,
	"lube distillation yields five heavy oil")
check(amount(recipes["ei-iron-stick-to-iron-parts"].ingredients, "iron-stick") == 4,
	"mechanical parts require four iron sticks")
for name, recipe_value in pairs(recipes) do
	if name:sub(1, 3) == "ei-" and name ~= "ei-gear-to-plates" then
		check(recipe_value.maximum_productivity == 0, name .. " has no recipe productivity")
	end
end
check(recipes["ei-gear-to-plates"].maximum_productivity == 0, "gear-to-plates has no recipe productivity")
check(amount(recipes["stone-bricks-stone-crushed"].ingredients, "stone-brick") == 1,
	"recipes from other mods are not changed")
check(#world.logs == 14, "each changed ESI recipe is logged once")

loops.data_final_fixes()
check(#world.logs == 14, "a second pass makes no changes")

local changed_source = make_world({ changed_source = true })
loops.data_final_fixes()
check(amount(changed_source.recipes["ei-gear-to-plates"].ingredients, "iron-gear-wheel") == 3,
	"a recipe with a changed source amount is left alone")
check(changed_source.recipes["ei-gear-to-plates"].maximum_productivity == 0.5,
	"a changed source productivity limit is left alone")

local vanilla = make_world({ no_mod = true })
loops.data_final_fixes()
check(amount(vanilla.recipes["ei-gear-to-plates"].ingredients, "iron-gear-wheel") == 2,
	"no ESI mod leaves recipe amounts unchanged")
check(vanilla.recipes["ei-gear-to-plates"].maximum_productivity == nil,
	"no ESI mod leaves productivity limits unchanged")
check(#vanilla.logs == 0, "no ESI mod emits no logs")

print("test_esi_loops: ok")
