---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Muluna replaces Athos's stone recipe with stone-crushed output; keep Athos's local ores available.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
local fix = require("prototypes.fixes.PlanetAthos.stone_crushing")

local muluna_recipe = {results = {{type = "item", name = "stone-crushed", amount = 3}}}
local technology = {effects = {
	{type = "unlock-recipe", recipe = "stone-crushing"},
	{type = "unlock-recipe", recipe = "stone-crushing__rigor_module_mod__10"},
	{type = "unlock-recipe", recipe = "unrelated-recipe"},
}}
rawset(_G, "mods", {PlanetAthos = "1.1.3", ["planet-muluna"] = "2.9.19"})
rawset(_G, "data", {raw = {recipe = { ["stone-crushing"] = muluna_recipe },
	technology = { ["planet-discovery-athos"] = technology }}})
fix.data_final_fixes()
---@type any
local restored = data.raw.recipe["athos-stone-crushing"]
check(restored and restored.categories[1] == "basic-crushing" and restored.category == nil
	and restored.energy_required == 2,
	"The Athos crushing recipe should be restored")
check(restored.results[1].name == "kr-sand" and restored.results[2].name == "iron-ore"
	and restored.results[3].name == "copper-ore" and restored.results[4].name == "sulfur",
	"The restored recipe should keep Athos outputs and use Krastorio sand")
check(restored.enabled == false and restored.allow_productivity == false and restored.auto_recycle == false
	and restored.hide_from_player_crafting == true and restored.subgroup == "raw-resource",
	"The restored recipe keeps its disabled, non-recyclable, hidden crafting settings")
check(restored.surface_conditions[1].property == "gravity" and restored.surface_conditions[1].min == 100
	and restored.ingredients[1].name == "stone" and restored.ingredients[1].amount == 1,
	"The restored recipe keeps its Athos gravity and stone input")
check(restored.results[1].ignored_by_productivity == 1
	and restored.results[2].shared_probability.min == 0 and restored.results[2].shared_probability.max == 0.14
	and restored.results[3].shared_probability.min == 0.22 and restored.results[3].shared_probability.max == 0.38
	and restored.results[4].shared_probability.min == 0.38 and restored.results[4].shared_probability.max == 0.40,
	"The restored recipe keeps its productivity marker and shared output chances")
check(#technology.effects == 2 and technology.effects[1].recipe == "unrelated-recipe"
	and technology.effects[2].recipe == "athos-stone-crushing",
	"Athos discovery should replace Muluna and Rigor unlocks only")
check(#logs == 4, "The recipe and each removed or added unlock should be logged")
fix.data_final_fixes()
check(#logs == 4 and #technology.effects == 2, "A repeated run should not duplicate changes")

local existing_technology = {effects = {
	{type = "unlock-recipe", recipe = "stone-crushing"},
	{type = "unlock-recipe", recipe = "stone-crushing__rigor_module_mod__10"},
	{type = "unlock-recipe", recipe = "unrelated-recipe"},
	{type = "unlock-recipe", recipe = "athos-stone-crushing"},
}}
rawset(_G, "data", {raw = {recipe = { ["stone-crushing"] = muluna_recipe },
	technology = { ["planet-discovery-athos"] = existing_technology }}})
logs = {}
fix.data_final_fixes()
local athos_unlocks = 0
for _, effect in ipairs(existing_technology.effects) do
	if effect.type == "unlock-recipe" and effect.recipe == "athos-stone-crushing" then
		athos_unlocks = athos_unlocks + 1
	end
end
check(#existing_technology.effects == 2 and athos_unlocks == 1,
	"An existing Athos unlock should not be duplicated")
check(#logs == 3, "The recipe and each removed unlock should be logged")

rawset(_G, "mods", {PlanetAthos = "1.1.3"})
rawset(_G, "data", {raw = {recipe = { ["stone-crushing"] = muluna_recipe }, technology = {}}})
logs = {}
fix.data_final_fixes()
check(data.raw.recipe["athos-stone-crushing"] == nil and #logs == 0,
	"The recipe should not be added without Muluna")

rawset(_G, "mods", {PlanetAthos = "1.1.3", ["planet-muluna"] = "2.9.19"})
rawset(_G, "data", {raw = {recipe = { ["stone-crushing"] = {results = {{type = "item", name = "stone"}} } }, technology = {}}})
logs = {}
fix.data_final_fixes()
check(data.raw.recipe["athos-stone-crushing"] == nil and #logs == 0,
	"A non-Muluna stone-crushing recipe is left alone")

rawset(_G, "mods", {PlanetAthos = "1.1.3", ["planet-muluna"] = "2.9.19"})
rawset(_G, "data", {raw = {recipe = {
	["stone-crushing"] = muluna_recipe,
	["athos-stone-crushing"] = {name = "athos-stone-crushing"},
}, technology = { ["planet-discovery-athos"] = {effects = {{type = "unlock-recipe", recipe = "stone-crushing"}}} }}})
fix.data_final_fixes()
check(#data.raw.technology["planet-discovery-athos"].effects == 1
	and data.raw.technology["planet-discovery-athos"].effects[1].recipe == "stone-crushing",
	"An Athos recipe already renamed by its author should be left alone")

print("test_mod_fixes_athos_stone_crushing: ok")
