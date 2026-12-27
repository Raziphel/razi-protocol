package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then error(message, 2) end
end

local function ingredient_name(ingredient)
	return ingredient.name or ingredient[1]
end

local function count_ingredient(ingredients, name)
	local result = 0
	for _, ingredient in ipairs(ingredients or {}) do
		if ingredient_name(ingredient) == name then result = result + 1 end
	end
	return result
end

local function amount_ingredient(ingredients, name)
	for _, ingredient in ipairs(ingredients or {}) do
		if ingredient_name(ingredient) == name then return ingredient.amount or ingredient[2] end
	end
end

local function build(missing_card)
	local technologies = {
		["kr-antimatter-reactor"] = {unit = {count = 2000, ingredients = {
			{name = "deep-space-tech-card", amount = 1}, {"deep-space-tech-card", 1},
			{name = "automation-science-pack", amount = 1}
		}}},
		["kr-antimatter-ammo"] = {unit = {count = 1000, ingredients = {
			{"deep-space-tech-card", 1}, {"military-science-pack", 1}
		}}},
		["kr-antimatter-reactor-equipment"] = {unit = {count = 1000, ingredients = {
			{"deep-space-tech-card", 1}, {"utility-science-pack", 1}
		}}},
		["kr-intergalactic-transceiver"] = {unit = {count = 10000, ingredients = {
			{"deep-space-tech-card", 1}
		}}}
	}
	local tools = {}
	for _, name in ipairs({"deep-space-tech-card", "beetlejuice-tech-card", "umbra-tech-card",
		"promethium-science-pack", "automation-science-pack", "military-science-pack", "utility-science-pack"}) do
		if name ~= missing_card then tools[name] = {} end
	end
	local logs = {}
	rawset(_G, "data", {raw = {technology = technologies, tool = tools, item = {}}})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	package.loaded["prototypes.compatibility.Krastorio2-spaced-out.antimatter_deep_space_loop"] = nil
	return technologies, logs, require("prototypes.compatibility.Krastorio2-spaced-out.antimatter_deep_space_loop")
end

local technologies, logs, fix = build()
fix.data_final_fixes()
local reactor = technologies["kr-antimatter-reactor"].unit
check(reactor.count == 2000, "The antimatter reactor keeps its research count")
check(count_ingredient(reactor.ingredients, "beetlejuice-tech-card") == 1
	and count_ingredient(reactor.ingredients, "umbra-tech-card") == 1,
	"The reactor costs one Beetlejuice card and one Umbra card")
check(amount_ingredient(reactor.ingredients, "beetlejuice-tech-card") == 1
	and amount_ingredient(reactor.ingredients, "umbra-tech-card") == 1,
	"The reactor card amounts are both one")
check(count_ingredient(reactor.ingredients, "deep-space-tech-card") == 0
	and count_ingredient(reactor.ingredients, "promethium-science-pack") == 0,
	"The reactor no longer costs Deep Space or Promethium science")
check(count_ingredient(reactor.ingredients, "automation-science-pack") == 1,
	"The reactor keeps its other science packs")
for _, name in ipairs({"kr-antimatter-ammo", "kr-antimatter-reactor-equipment", "kr-intergalactic-transceiver"}) do
	local ingredients = technologies[name].unit.ingredients
	check(count_ingredient(ingredients, "promethium-science-pack") == 1
		and count_ingredient(ingredients, "deep-space-tech-card") == 0,
		name .. " keeps the Promethium fallback")
end
check(#logs == 4 and logs[1] ==
	"razi-protocol: kr-antimatter-reactor costs Beetlejuice and Umbra cards instead of the Deep Space card",
	"The reactor and remaining antimatter card replacements are logged")
fix.data_final_fixes()
check(#logs == 4, "A repeated pass does not log replacements again")

for _, missing in ipairs({"beetlejuice-tech-card", "umbra-tech-card"}) do
	local fallback, fallback_logs, fallback_fix = build(missing)
	fallback_fix.data_final_fixes()
	local ingredients = fallback["kr-antimatter-reactor"].unit.ingredients
	check(count_ingredient(ingredients, "promethium-science-pack") == 1
		and count_ingredient(ingredients, "deep-space-tech-card") == 0,
		"A missing system card keeps the original Promethium fallback")
	check(#fallback_logs == 4 and fallback_logs[1] ==
		"razi-protocol: kr-antimatter-reactor keeps promethium science, a system card is missing",
		"The missing system card is logged")
end

local reactor_ingredients = technologies["kr-antimatter-reactor"].unit.ingredients
for index = #reactor_ingredients, 1, -1 do
	if ingredient_name(reactor_ingredients[index]) == "beetlejuice-tech-card"
		or ingredient_name(reactor_ingredients[index]) == "umbra-tech-card" then
		table.remove(reactor_ingredients, index)
	end
end
table.insert(reactor_ingredients, {name = "deep-space-tech-card", amount = 1})
rawset(_G, "data", {raw = {technology = technologies, tool = {
	["deep-space-tech-card"] = {}, ["promethium-science-pack"] = {},
	["automation-science-pack"] = {}, ["military-science-pack"] = {}, ["utility-science-pack"] = {}
}, item = {}}})
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
fix.data_final_fixes()
check(count_ingredient(technologies["kr-antimatter-reactor"].unit.ingredients, "promethium-science-pack") == 1
	and #logs == 5 and logs[5] ==
		"razi-protocol: kr-antimatter-reactor keeps promethium science, a system card is missing",
	"A missing card uses the fallback and logs the replacement once (packs: "
		.. count_ingredient(technologies["kr-antimatter-reactor"].unit.ingredients, "promethium-science-pack")
		.. ", logs: " .. #logs .. ")")

local absent_unit, absent_logs, absent_fix = build()
for _, name in ipairs({"kr-antimatter-reactor", "kr-antimatter-ammo", "kr-antimatter-reactor-equipment",
	"kr-intergalactic-transceiver"}) do
	absent_unit[name].unit = nil
end
absent_fix.data_final_fixes()
check(#absent_logs == 0, "Technologies without research units are left alone")

local no_technologies_logs = {}
rawset(_G, "data", {raw = {}})
rawset(_G, "log", function(message) no_technologies_logs[#no_technologies_logs + 1] = message end)
fix.data_final_fixes()
check(#no_technologies_logs == 0, "Missing technology prototypes are left alone")

print("test_antimatter_deep_space_loop: ok")
