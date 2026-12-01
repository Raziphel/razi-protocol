---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)
rawset(_G, "mods", { ["Krastorio2-spaced-out"] = true })

local fix = require("prototypes.fixes.Krastorio2-spaced-out.k2so_tech_card_cooling")

local function has_unlock(technology, recipe_name)
	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
			return true
		end
	end
	return false
end

local function count_unlocks(technology, recipe_name)
	local count = 0
	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
			count = count + 1
		end
	end
	return count
end

local function make_world(include_quantum_computer)
	logs = {}
	local technologies = {
		["previous-tech"] = {effects = {
			{type = "unlock-recipe", recipe = "kr-iron-cooling"},
			{type = "unlock-recipe", recipe = "kr-hidden-cooling"},
		}},
		["cube-mastery-5"] = {effects = {{type = "unlock-recipe", recipe = "kr-iron-cubic"}}},
	}
	if include_quantum_computer then
		technologies["kr-quantum-computer"] = {effects = {{type = "give-item", item = "quantum-computer"}}}
	end
	local recipes = {
		["kr-iron"] = {},
		["kr-iron-cooling"] = {categories = {"kr-tech-cards-cooling"}},
		["kr-iron-cubic"] = {categories = {"kr-tech-cards-cooling"}},
		["kr-hidden"] = {},
		["kr-hidden-cooling"] = {hidden = true, categories = {"kr-tech-cards-cooling"}},
	}
	rawset(_G, "data", {raw = {
		technology = technologies,
		recipe = recipes,
		["assembling-machine"] = {
			quantum = {crafting_categories = {"kr-tech-cards-cooling"}},
		},
		planet = {nauvis = {surface_properties = {}}},
	}})
	return technologies
end

local technologies = make_world(true)
fix.data_final_fixes()
check(not has_unlock(technologies["previous-tech"], "kr-iron-cooling"),
	"The previous technology no longer unlocks a visible kr- cooling recipe")
check(has_unlock(technologies["kr-quantum-computer"], "kr-iron-cooling"),
	"The quantum computer unlocks the visible kr- cooling recipe")
check(has_unlock(technologies["cube-mastery-5"], "kr-iron-cubic")
	and not has_unlock(technologies["kr-quantum-computer"], "kr-iron-cubic"),
	"A cubic recipe keeps its cube-mastery-5 unlock")
check(has_unlock(technologies["previous-tech"], "kr-hidden-cooling")
	and not has_unlock(technologies["kr-quantum-computer"], "kr-hidden-cooling"),
	"A hidden recipe keeps its existing unlock")
check(count_unlocks(technologies["kr-quantum-computer"], "kr-iron-cooling") == 1
	and #logs == 1 and logs[1]:find("moved unlock%-recipe", 1),
	"The moved unlock is added once and logged")

local log_count = #logs
fix.data_final_fixes()
check(count_unlocks(technologies["kr-quantum-computer"], "kr-iron-cooling") == 1
	and #logs == log_count,
	"A repeated run makes no unlock changes")

technologies = make_world(false)
local previous_effect_count = #technologies["previous-tech"].effects
fix.data_final_fixes()
check(#technologies["previous-tech"].effects == previous_effect_count
	and has_unlock(technologies["previous-tech"], "kr-iron-cooling"),
	"Without kr-quantum-computer, no unlocks are changed")

rawset(_G, "mods", {})
rawset(_G, "data", {raw = {technology = {}, recipe = {}}})
fix.data_final_fixes()

print("test_k2so_tech_card_cooling_unlock: ok")
