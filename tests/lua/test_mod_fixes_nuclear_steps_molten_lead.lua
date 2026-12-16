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
	}}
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

print("test_mod_fixes_nuclear_steps_molten_lead: ok")
