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

local fix = require("prototypes.fixes.Krastorio2-spaced-out.glass_recycling")

local function recycling(categories, amount)
	local recipe = {
		categories = categories or {"recycling"},
		ingredients = {{type = "item", name = "kr-glass", amount = amount or 1}},
		results = {{type = "item", name = "kr-sand", amount = 2}},
	}
	return recipe
end

local function world(with_kept_recipe, self_recycling, glass_recipe)
	logs = {}
	local recipes = {
		["glass-recycling"] = recycling({"recycling"}),
		["foliax-glass-recycling"] = recycling({"crafting", "recycling"}),
		["planetaris-glass-panel-recycling"] = recycling({"recycling"}),
		["unrelated-glass-recycling"] = recycling({"recycling"}, 2),
	}
	if with_kept_recipe ~= false then
		recipes["kr-glass-recycling"] = recycling({"recycling", "crafting"})
		recipes["kr-glass-recycling"].name = "kr-glass-recycling"
		if self_recycling then
			recipes["kr-glass-recycling"].ingredients[1].ignored_by_stats = 1
			recipes["kr-glass-recycling"].results = {{type = "item", name = "kr-glass", amount = 1,
				independent_probability = 0.25}}
		end
	end
	recipes["kr-glass"] = glass_recipe or {ingredients = {{type = "item", name = "kr-sand", amount = 16}},
		results = {{type = "item", name = "kr-glass", amount = 8}}}
	local raw = {
		recipe = recipes,
		technology = {test = {effects = {
			{type = "unlock-recipe", recipe = "glass-recycling"},
			{type = "change-recipe-productivity", recipe = "foliax-glass-recycling", change = 0.1},
			{type = "unlock-recipe", recipe = "unrelated-glass-recycling"},
		}}},
		["assembling-machine"] = {test = {fixed_recipe = "planetaris-glass-panel-recycling"}},
	}
	rawset(_G, "data", {raw = raw})
	return raw
end

local raw = world()
fix.data_final_fixes()
check(raw.recipe["kr-glass-recycling"] ~= nil, "The Krastorio 2 recycler should remain")
for _, name in ipairs({"glass-recycling", "foliax-glass-recycling", "planetaris-glass-panel-recycling"}) do
	check(raw.recipe[name] == nil, name .. " should be removed")
end
check(raw.recipe["unrelated-glass-recycling"] ~= nil, "A recipe with a different input amount should stay")
check(#raw.technology.test.effects == 1
	and raw.technology.test.effects[1].recipe == "unrelated-glass-recycling", "Removed recipes should lose all references")
check(raw["assembling-machine"].test.fixed_recipe == nil, "A removed fixed recipe should be cleared")
check(#logs == 3, "Every removed glass recycler should be logged")

-- Without a matching Krastorio 2 recipe, the competitors remain untouched.
raw = world(false)
local before = raw.recipe["glass-recycling"]
fix.data_final_fixes()
check(raw.recipe["glass-recycling"] == before and raw.recipe["foliax-glass-recycling"]
	and raw.recipe["planetaris-glass-panel-recycling"], "No competitors should be removed without the kept recipe")
check(#logs == 0, "The no-op case should stay quiet")

-- A kept recipe that no longer has the expected input does not trigger removal.
raw = world()
raw.recipe["kr-glass-recycling"].ingredients[1].amount = 2
fix.data_final_fixes()
check(raw.recipe["glass-recycling"] ~= nil and #logs == 0, "A changed kept recipe should not remove competitors")

-- Without AAI Industry, the self-recycling K2 recipe returns a quarter of K2 glass sand.
raw = world(true, true)
fix.data_final_fixes()
local sand = raw.recipe["kr-glass-recycling"].results[1]
check(#raw.recipe["kr-glass-recycling"].results == 1 and sand.type == "item" and sand.name == "kr-sand"
	and sand.amount == 0 and sand.extra_count_fraction == 0.5,
	"A self-recycling K2 recipe should return half a sand")
check(raw.recipe["kr-glass-recycling"].ingredients[1].ignored_by_stats == nil,
	"A self-recycling K2 recipe should count its glass input in production statistics")
check(raw.recipe["glass-recycling"] == nil and raw.recipe["foliax-glass-recycling"] == nil
	and raw.recipe["planetaris-glass-panel-recycling"] == nil, "Competitors should be removed after the replacement")
check(logs[1]:find("returns 0.5 kr-sand", 1, true), "The sand replacement should be logged")
local stats_log_count = 0
for _, line in ipairs(logs) do
	if line:find("counts its kr-glass input in production statistics", 1, true) then
		stats_log_count = stats_log_count + 1
	end
end
check(stats_log_count == 1, "Removing the stats exclusion should be logged once")

-- An unexpected K2 glass recipe leaves the self-recycler and every competitor untouched.
raw = world(true, true, {ingredients = {{type = "item", name = "stone", amount = 16}},
	results = {{type = "item", name = "kr-glass", amount = 8}}})
fix.data_final_fixes()
check(raw.recipe["kr-glass-recycling"].results[1].name == "kr-glass"
	and raw.recipe["glass-recycling"] and raw.recipe["foliax-glass-recycling"]
	and raw.recipe["planetaris-glass-panel-recycling"], "Unexpected glass input should leave all recipes untouched")
check(raw.recipe["kr-glass-recycling"].ingredients[1].ignored_by_stats == 1,
	"Unexpected glass input should leave its production-statistics field untouched")
check(#logs == 1 and logs[1]:find("unexpected form", 1, true), "The unexpected K2 recipe should be logged")

print("test_glass_recycling: ok")
