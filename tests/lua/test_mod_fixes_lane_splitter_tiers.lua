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

local fix = require("prototypes.fixes.lane-balancers.hidden_splitters")

local function has_unlock(technology, recipe_name)
	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
			return true
		end
	end
	return false
end

local function make_world(options)
	options = options or {}
	logs = {}
	local technologies = {
		["ribbonia-tech-lane-splitter"] = {effects = {
			{type = "unlock-recipe", recipe = "kr-superior-lane-splitter"},
			{type = "unlock-recipe", recipe = "kr-crush-kr-superior-lane-splitter"},
			{type = "unlock-recipe", recipe = "yeet-item-kr-superior-lane-splitter"},
			{type = "unlock-recipe", recipe = "kr-crush-kr-advanced-lane-splitter"},
			{type = "unlock-recipe", recipe = "yeet-item-kr-advanced-lane-splitter"},
			{type = "unlock-recipe", recipe = "ribbonia-lane-splitter"},
		}},
		["kr-logistic-5"] = {
			prerequisites = options.fluid_recycler_ancestor and {"lane-balancer-tech"} or nil,
			effects = {{type = "give-item", item = "kr-superior-lane-splitter"}},
		},
		["fluid-recycler"] = {
			prerequisites = options.fluid_recycler_cycle and {"kr-logistic-5"} or nil,
		},
		["kr-logistic-4"] = {
			hidden = options.hidden_logistic_4 ~= false,
			effects = {{type = "unlock-recipe", recipe = "kr-advanced-loader"}},
		},
	}
	if options.missing_logistic_5 then
		technologies["kr-logistic-5"] = nil
	end
	if options.missing_fluid_recycler then
		technologies["fluid-recycler"] = nil
	end
	if options.fluid_recycler_ancestor then
		technologies["lane-balancer-tech"] = {prerequisites = {"fluid-recycler"}}
	end
	rawset(_G, "data", {raw = {
		technology = technologies,
		recipe = {},
		["lane-splitter"] = {},
	}})
	return technologies
end

local technologies = make_world()
fix.data_final_fixes()

for _, recipe_name in ipairs({
	"kr-superior-lane-splitter",
	"kr-crush-kr-superior-lane-splitter",
	"yeet-item-kr-superior-lane-splitter",
}) do
	check(not has_unlock(technologies["ribbonia-tech-lane-splitter"], recipe_name),
		"Ribbonia no longer unlocks " .. recipe_name)
	check(has_unlock(technologies["kr-logistic-5"], recipe_name),
		"Superior logistics unlocks " .. recipe_name)
end
check(not has_unlock(technologies["ribbonia-tech-lane-splitter"], "kr-crush-kr-advanced-lane-splitter")
	and not has_unlock(technologies["ribbonia-tech-lane-splitter"], "yeet-item-kr-advanced-lane-splitter"),
	"Ribbonia no longer unlocks recipes for the hidden advanced lane splitter")
check(has_unlock(technologies["ribbonia-tech-lane-splitter"], "ribbonia-lane-splitter"),
	"Ribbonia's own lane splitter unlock stays")
check(not has_unlock(technologies["kr-logistic-4"], "kr-advanced-loader"),
	"A hidden kr-logistic-4 no longer unlocks the advanced loader")
check(#technologies["kr-logistic-5"].effects == 4
	and technologies["kr-logistic-5"].effects[1].type == "give-item",
	"Superior unlocks are added without removing other effects")
check(#technologies["kr-logistic-5"].prerequisites == 1
	and technologies["kr-logistic-5"].prerequisites[1] == "fluid-recycler",
	"Superior logistics requires the machine that makes its splitter")
local prerequisite_logged = false
for _, line in ipairs(logs) do
	if line:find("kr-logistic-5 requires fluid-recycler:", 1, true) then
		prerequisite_logged = true
	end
end
check(#logs == 7 and prerequisite_logged,
	"Each unlock transfer, removal, and prerequisite addition is logged")

local log_count = #logs
fix.data_final_fixes()
check(#logs == log_count and #technologies["kr-logistic-5"].effects == 4,
	"A second run makes no further changes")

technologies = make_world({fluid_recycler_ancestor = true})
fix.data_final_fixes()
check(#technologies["kr-logistic-5"].prerequisites == 1
	and technologies["kr-logistic-5"].prerequisites[1] == "lane-balancer-tech"
	and #logs == 6,
	"An existing transitive fluid-recycler prerequisite is not duplicated")

technologies = make_world({missing_fluid_recycler = true})
fix.data_final_fixes()
check(technologies["kr-logistic-5"].prerequisites == nil and #logs == 6,
	"Without fluid-recycler, no machine prerequisite is added")

technologies = make_world({fluid_recycler_cycle = true})
fix.data_final_fixes()
local cycle_logged = false
for _, line in ipairs(logs) do
	if line:find("would create a prerequisite cycle", 1, true) then
		cycle_logged = true
	end
end
check(technologies["kr-logistic-5"].prerequisites == nil
	and cycle_logged,
	"A prerequisite cycle is not introduced")

technologies = make_world({missing_logistic_5 = true})
fix.data_final_fixes()
for _, recipe_name in ipairs({
	"kr-superior-lane-splitter",
	"kr-crush-kr-superior-lane-splitter",
	"yeet-item-kr-superior-lane-splitter",
}) do
	check(has_unlock(technologies["ribbonia-tech-lane-splitter"], recipe_name),
		"Without kr-logistic-5, " .. recipe_name .. " stays with Ribbonia")
end
check(not has_unlock(technologies["ribbonia-tech-lane-splitter"], "kr-crush-kr-advanced-lane-splitter")
	and not has_unlock(technologies["ribbonia-tech-lane-splitter"], "yeet-item-kr-advanced-lane-splitter"),
	"The hidden advanced splitter unlocks are still removed when kr-logistic-5 is absent")
local superior_unlock_moved = false
for _, line in ipairs(logs) do
	if line:find(": moved unlock-recipe", 1, true) then
		superior_unlock_moved = true
	end
end
check(#logs == 3 and not superior_unlock_moved,
	"No superior unlock is transferred when kr-logistic-5 is absent")

technologies = make_world({hidden_logistic_4 = false})
fix.data_final_fixes()
check(has_unlock(technologies["kr-logistic-4"], "kr-advanced-loader"),
	"A visible kr-logistic-4 keeps its advanced loader unlock")

rawset(_G, "data", {raw = {technology = {}, recipe = {}, ["lane-splitter"] = {}}})
fix.data_final_fixes()

local items = {["kr-advanced-splitter"] = {hidden = true}, ["kr-advanced-lane-splitter"] = {}, ["turbo-splitter"] = {}, ["turbo-lane-splitter"] = {}}
local lane_splitters = {
	["express-lane-splitter"] = {next_upgrade = "kr-advanced-lane-splitter"},
	["kr-advanced-lane-splitter"] = {next_upgrade = "kr-superior-lane-splitter"},
	["turbo-lane-splitter"] = {next_upgrade = "kr-superior-lane-splitter"},
}
rawset(_G, "data", {raw = {
	technology = {},
	item = items,
	recipe = {
		["kr-advanced-lane-splitter"] = {ingredients = {{type = "item", name = "kr-advanced-splitter", amount = 1}}},
		["turbo-lane-splitter"] = {ingredients = {{type = "item", name = "turbo-splitter", amount = 1}}},
	},
	["lane-splitter"] = lane_splitters,
}})
fix.data_final_fixes()
check(data.raw.recipe["kr-advanced-lane-splitter"].hidden, "The lane splitter of a hidden splitter has no recipe")
check(items["kr-advanced-lane-splitter"].hidden and lane_splitters["kr-advanced-lane-splitter"].hidden,
	"The item and the building nothing makes are hidden too")
check(items["kr-advanced-lane-splitter"].hidden_in_factoriopedia
	and lane_splitters["kr-advanced-lane-splitter"].hidden_in_factoriopedia,
	"The hidden lane splitter item and entity stay out of Factoriopedia")
check(lane_splitters["kr-advanced-lane-splitter"].next_upgrade == nil
	and lane_splitters["express-lane-splitter"].next_upgrade == "kr-superior-lane-splitter"
	and lane_splitters["turbo-lane-splitter"].next_upgrade == "kr-superior-lane-splitter",
	"A hidden lane splitter has no upgrade, the chain skips it")
check(not items["turbo-lane-splitter"].hidden and not lane_splitters["turbo-lane-splitter"].hidden,
	"The lane splitter of a visible splitter stays")

print("test_mod_fixes_lane_splitter_tiers: ok")
