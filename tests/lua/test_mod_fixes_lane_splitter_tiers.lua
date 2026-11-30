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
		["kr-logistic-5"] = {effects = {{type = "give-item", item = "kr-superior-lane-splitter"}}},
		["kr-logistic-4"] = {
			hidden = options.hidden_logistic_4 ~= false,
			effects = {{type = "unlock-recipe", recipe = "kr-advanced-loader"}},
		},
	}
	if options.missing_logistic_5 then
		technologies["kr-logistic-5"] = nil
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
check(#logs == 6, "Each unlock transfer and removal is logged")

local log_count = #logs
fix.data_final_fixes()
check(#logs == log_count and #technologies["kr-logistic-5"].effects == 4,
	"A second run makes no further changes")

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

print("test_mod_fixes_lane_splitter_tiers: ok")
