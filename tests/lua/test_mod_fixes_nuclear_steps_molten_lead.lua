---@diagnostic disable: missing-fields, inject-field, lowercase-global
-- Keep Nuclear Steps' lead recipe and unlock separate from Muria's same-named recipe.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local fix = require("prototypes.compatibility.nuclear-steps.molten_lead_recipe")

local function make_world(options)
	options = options or {}
	logs = {}
	local original = {categories = {"leadworking"}, ingredients = {
		{type = "item", name = "lead", amount = 10},
		{type = "fluid", name = "hydrogen", amount = 100},
	}, results = {{type = "fluid", name = "molten-lead", amount = 100}}}
	local technology = {effects = {
		{type = "unlock-recipe", recipe = "molten-lead"},
		{type = "unlock-recipe", recipe = "nuclear-steps-fast-neutron-reactor-core"},
		{type = "unlock-recipe", recipe = "fast-neutron-reactor-heat-exchanger"},
	}}
	local raw = {recipe = { ["molten-lead"] = original }, technology = {
		["nuclear-steps-fast-neutron-reactor"] = technology,
		["advanced-lead-processing"] = {effects = {{type = "unlock-recipe", recipe = "molten-lead"}}},
	}, ["recipe-category"] = {leadworking = {type = "recipe-category", name = "leadworking"}},
	fluid = {hydrogen = {type = "fluid", name = "hydrogen"}}}
	rawset(_G, "mods", options.no_mod and {} or {
		["nuclear-steps"] = "0.4.3",
		Muria = "1.11.6",
	})
	rawset(_G, "data", {raw = raw, extend = function(_, prototypes)
		for _, prototype in ipairs(prototypes) do
			raw[prototype.type][prototype.name] = prototype
		end
	end})
	return raw, original, technology
end

local function make_nuclear_last_world()
	local raw = make_world()
	local nuclear = {
		type = "recipe",
		name = "molten-lead",
		icon = "__nuclear-steps-assets-1__/graphics/icons/molten-lead.png",
		ingredients = {{type = "item", name = "lead", amount = 1}},
		results = {{type = "fluid", name = "molten-lead", amount = 3}},
		energy_required = 1,
		categories = {"high-energy-processing"},
		allow_productivity = true,
		auto_recycle = false,
		subgroup = "asteroid-0-intermediates",
		order = "g[molten-lead]",
	}
	raw.recipe["molten-lead"] = nuclear
	return raw, nuclear
end

local function check_muria_recipe(recipe)
	check(recipe.type == "recipe" and recipe.name == "molten-lead", "Muria recipe keeps its prototype identity")
	check(recipe.icon == "__Muria-Graphics__/graphics/icons/molten-lead.png", "Muria recipe uses its icon")
	check(recipe.enabled == false and recipe.subgroup == "muria-leadworking" and recipe.order == "d",
		"Muria recipe is disabled and ordered in its leadworking subgroup")
	check(recipe.energy_required == 16 and recipe.allow_productivity == true and recipe.auto_recycle == false,
		"Muria recipe keeps its processing flags")
	check(#recipe.ingredients == 2 and recipe.ingredients[1].type == "item" and recipe.ingredients[1].name == "lead"
		and recipe.ingredients[1].amount == 10 and recipe.ingredients[2].type == "fluid"
		and recipe.ingredients[2].name == "hydrogen" and recipe.ingredients[2].amount == 100,
		"Muria recipe uses lead and hydrogen")
	check(#recipe.results == 1 and recipe.results[1].type == "fluid" and recipe.results[1].name == "molten-lead"
		and recipe.results[1].amount == 100 and #recipe.categories == 1 and recipe.categories[1] == "leadworking",
		"Muria recipe produces molten lead in leadworking")
end

-- When Muria loads last, data() leaves its recipe untouched.
local muria_last_raw = make_world()
local muria_last_recipe = muria_last_raw.recipe["molten-lead"]
fix.data()
check(muria_last_raw.recipe["molten-lead"] == muria_last_recipe and #logs == 0,
	"a Muria recipe loaded last is left unchanged")

-- When Nuclear Steps loads last, restore Muria before later updates can replace hydrogen.
local late_raw, nuclear_recipe = make_nuclear_last_world()
local lead_fluid = {type = "fluid", name = "molten-lead", default_temperature = 500}
late_raw.fluid["molten-lead"] = lead_fluid
rawget(_G, "data").raw = late_raw
fix.data()
---@type any
local restored = late_raw.recipe["molten-lead"]
check(restored ~= nil, "Muria recipe is restored")
check(restored ~= nuclear_recipe, "Nuclear Steps recipe is replaced")
check_muria_recipe(restored)
check(late_raw.fluid["molten-lead"] == lead_fluid, "Muria's molten lead fluid is left unchanged")
check(#logs == 1 and logs[1]:find("molten%-lead"), "recipe restoration is logged")
local restoration_log_count = #logs
fix.data()
check(late_raw.recipe["molten-lead"] == restored and #logs == restoration_log_count,
	"a second data pass changes nothing and writes no log")
fix.data_final_fixes()
check(late_raw.recipe["razi-nuclear-steps-molten-lead"] ~= nil,
	"the separate Nuclear Steps recipe is created after restoring Muria")
check(late_raw.recipe["molten-lead"] == restored, "data-final-fixes leaves Muria's recipe in place")

for _, missing in ipairs({"recipe", "category", "technology", "leadworking", "hydrogen", "unlock"}) do
	local guarded_raw = make_nuclear_last_world()
	---@type any
	local guarded_recipe = guarded_raw.recipe["molten-lead"]
	if missing == "recipe" then guarded_raw.recipe["molten-lead"] = nil end
	if missing == "category" then guarded_recipe.categories = {"other-category"} end
	if missing == "technology" then guarded_raw.technology["advanced-lead-processing"] = nil end
	if missing == "leadworking" then guarded_raw["recipe-category"].leadworking = nil end
	if missing == "hydrogen" then guarded_raw.fluid.hydrogen = nil end
	if missing == "unlock" then
		---@type any
		local advanced_technology = guarded_raw.technology["advanced-lead-processing"]
		advanced_technology.effects = {}
	end
	rawget(_G, "data").raw = guarded_raw
	---@type any
	local before = guarded_raw.recipe["molten-lead"]
	local before_logs = #logs
	fix.data()
	check(guarded_raw.recipe["molten-lead"] == before, "missing " .. missing .. " condition leaves recipe unchanged")
	check(#logs == before_logs, "missing " .. missing .. " condition writes no log")
end

local data_file = assert(io.open("data.lua", "r"))
local data_source = data_file:read("*a")
data_file:close()
check(data_source:find('molten_lead_recipe"%)%.data%(%)') ~= nil,
	"data.lua calls molten_lead_recipe.data()")

local raw, original, technology = make_world()
fix.data_final_fixes()
---@type any
local replacement = assert(raw.recipe["razi-nuclear-steps-molten-lead"],
	"a separate Nuclear Steps recipe is created")
check(replacement.enabled == false and replacement.energy_required == 1
	and replacement.categories[1] == "high-energy-processing", "the new recipe uses Nuclear Steps' early recipe data")
check(replacement.ingredients[1].name == "lead" and replacement.ingredients[1].amount == 1
	and replacement.results[1].name == "molten-lead" and replacement.results[1].amount == 3,
	"the new recipe keeps Nuclear Steps' input and output")
check(original.categories[1] == "leadworking" and original.results[1].amount == 100,
	"Muria's recipe is left unchanged")
check(technology.effects[1].recipe == "razi-nuclear-steps-molten-lead"
	and technology.effects[2].recipe == "nuclear-steps-fast-neutron-reactor-core"
	and technology.effects[3].recipe == "fast-neutron-reactor-heat-exchanger",
	"only the conflicting unlock is repointed")
local log_count = #logs
fix.data_final_fixes()
check(#logs == log_count and technology.effects[1].recipe == "razi-nuclear-steps-molten-lead",
	"a second pass is idempotent")

raw, original, technology = make_world({no_mod = true})
fix.data_final_fixes()
check(raw.recipe["razi-nuclear-steps-molten-lead"] == nil and technology.effects[1].recipe == "molten-lead"
	and original.categories[1] == "leadworking",
	"without Nuclear Steps nothing changes")

raw, original, technology = make_world()
original.categories = {"high-energy-processing"}
fix.data_final_fixes()
check(raw.recipe["razi-nuclear-steps-molten-lead"] == nil and technology.effects[1].recipe == "molten-lead",
	"an intact Nuclear Steps recipe needs no repair")

-- Existing saves whose fast reactor was researched need the new recipe unlocked once.
local researched_recipe, unresearched_recipe = {enabled = false}, {enabled = false}
local forces = {
	player = {name = "player", technologies = {
		["nuclear-steps-fast-neutron-reactor"] = {researched = true},
	}, recipes = { ["razi-nuclear-steps-molten-lead"] = researched_recipe }},
	ally = {name = "ally", technologies = {
		["nuclear-steps-fast-neutron-reactor"] = {researched = false},
	}, recipes = { ["razi-nuclear-steps-molten-lead"] = unresearched_recipe }},
}
rawset(_G, "script", {active_mods = { ["nuclear-steps"] = "0.4.3", ["planet-ferrum"] = "0.1.6" }})
rawset(_G, "game", {forces = forces})
logs = {}
dofile("migrations/nuclear-steps-molten-lead.lua")
check(researched_recipe.enabled == true, "the researched reactor unlocks its replacement recipe on an existing save")
check(unresearched_recipe.enabled == false, "an unresearched reactor does not unlock the recipe")
check(#logs == 1 and logs[1]:find("^razi%-protocol: "), "the save migration logs the unlock")

researched_recipe.enabled = false
unresearched_recipe.enabled = false
logs = {}
dofile("migrations/nuclear-steps-molten-lead-restored.lua")
check(researched_recipe.enabled == true, "the replacement migration unlocks the recipe for a researched reactor")
check(unresearched_recipe.enabled == false, "the replacement migration keeps the recipe locked without research")
check(#logs == 1 and logs[1]:find("^razi%-protocol: "), "the replacement migration logs the unlock")

print("test_mod_fixes_nuclear_steps_molten_lead: ok")
