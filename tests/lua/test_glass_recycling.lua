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

local function recycling(category, categories, amount)
	local recipe = {
		ingredients = {{type = "item", name = "kr-glass", amount = amount or 1}},
		results = {{type = "item", name = "kr-sand", amount = 2}},
	}
	if categories then
		recipe.categories = categories
	else
		recipe.category = category
	end
	return recipe
end

local function world(with_kept_recipe)
	logs = {}
	local recipes = {
		["glass-recycling"] = recycling("recycling"),
		["foliax-glass-recycling"] = recycling(nil, {"crafting", "recycling"}),
		["planetaris-glass-panel-recycling"] = recycling("recycling"),
		["unrelated-glass-recycling"] = recycling("recycling", nil, 2),
	}
	if with_kept_recipe ~= false then
		recipes["kr-glass-recycling"] = recycling(nil, {"recycling", "crafting"})
		recipes["kr-glass-recycling"].name = "kr-glass-recycling"
	end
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

print("test_glass_recycling: ok")
