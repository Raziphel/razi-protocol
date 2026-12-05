---@diagnostic disable: undefined-field
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function world()
	local raw = {
		["transport-belt"] = {
			["foliax-transport-belt"] = {speed = 0.1875},
			["bioluminescent-foliax-transport-belt"] = {speed = 0.1875},
			["foliax-transport-belt_panglia_fast_version"] = {speed = 9.375},
			["turbo-transport-belt"] = {speed = 0.125},
		},
		["underground-belt"] = {["foliax-underground-belt"] = {speed = 0.1875, max_distance = 31}},
		["splitter"] = {["foliax-splitter"] = {speed = 0.1875}},
		["loader-1x1"] = {["aai-foliax-loader"] = {speed = 0.1875}},
		technology = {
			["foliax-belts"] = {effects = {
				{type = "unlock-recipe", recipe = "foliax-transport-belt"},
				{type = "bulk-inserter-capacity-bonus", modifier = 2},
			}},
			["foliax-belts-fast"] = {effects = {{type = "bulk-inserter-capacity-bonus", modifier = 4}}},
			["foliax-belts-express"] = {effects = {{type = "bulk-inserter-capacity-bonus", modifier = 6}}},
			["inserter-capacity-bonus-1"] = {effects = {{type = "bulk-inserter-capacity-bonus", modifier = 1}}},
			["automation"] = {unit = {ingredients = {{"automation-science-pack", 1}}}},
			["ribbonia-tech-lds"] = {unit = {ingredients = {{"electronic-circuit", 1}}}},
			["foliax-recipe-unlock"] = {effects = {{type = "unlock-recipe", recipe = "iron-plate-arcane-infusion-epic"}}},
			["foliax-mixed-unlocks"] = {effects = {
				{type = "unlock-recipe", recipe = "automation-science-pack-arcane-infusion-normal"},
				{type = "unlock-recipe", recipe = "iron-plate-arcane-infusion-rare"},
				{type = "unlock-recipe", recipe = "electronic-circuit-arcane-infusion-epic"},
				{type = "unlock-recipe", recipe = "iron-plate-arcane-infusion-normal"},
			}},
		},
		["rocket-silo"] = {
			["foliax-rocket-silo"] = {surface_conditions = {{property = "pressure", max = 300000}}},
			["foliax-rocket-silo-PlanetsLib-muluna"] = {},
			["rocket-silo"] = {},
		},
		["surface-property"] = {["arcane-botany"] = {}},
		lab = {["ribbonia-maintenance-station"] = {inputs = {"electronic-circuit", "spoilage"}}},
		quality = {epic = {level = 3}, legendary = {level = 5}},
		recipe = {},
	}
	for _, item in ipairs({"iron-plate", "electronic-circuit", "automation-science-pack"}) do
		for _, from in ipairs({"normal", "uncommon", "rare", "epic"}) do
			raw.recipe[item .. "-arcane-infusion-" .. from] = {
				results = {{type = "item", name = item, amount = 1, quality_change = 1, quality_max = "legendary"}},
			}
		end
	end
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", {foliax = "3.0.13"})
	rawset(_G, "log", function() end)
	return raw
end

local raw = world()
require("prototypes.balance.foliax.belts").data_final_fixes()
check(raw["transport-belt"]["foliax-transport-belt"].speed == 0.125, "the Foliax belt runs at the turbo speed")
check(raw["transport-belt"]["bioluminescent-foliax-transport-belt"].speed == 0.125, "its bioluminescent copy follows")
check(raw["transport-belt"]["foliax-transport-belt_panglia_fast_version"].speed == 6.25,
	"the Panglia fast version keeps its ratio")
check(raw["underground-belt"]["foliax-underground-belt"].speed == 0.125
	and raw["underground-belt"]["foliax-underground-belt"].max_distance == 31,
	"the underground slows and keeps its reach")
check(raw.splitter["foliax-splitter"].speed == 0.125 and raw["loader-1x1"]["aai-foliax-loader"].speed == 0.125,
	"the splitter and the loader follow")
check(raw["transport-belt"]["turbo-transport-belt"].speed == 0.125, "other belts are unchanged")
check(#raw.technology["foliax-belts"].effects == 1 and raw.technology["foliax-belts"].effects[1].type == "unlock-recipe",
	"the Foliax belts keep their unlocks and lose the bulk bonus")
check(#raw.technology["foliax-belts-fast"].effects == 0 and #raw.technology["foliax-belts-express"].effects == 0,
	"the faster Foliax belts lose the bulk bonus")
check(#raw.technology["inserter-capacity-bonus-1"].effects == 1, "base inserter bonuses stay")
require("prototypes.balance.foliax.belts").data_final_fixes()
check(raw["transport-belt"]["foliax-transport-belt"].speed == 0.125, "a second run does not slow the belts again")

require("prototypes.balance.foliax.rocket_silo").data_final_fixes()
local silo = raw["rocket-silo"]["foliax-rocket-silo"]
check(#silo.surface_conditions == 2 and silo.surface_conditions[2].property == "arcane-botany"
	and silo.surface_conditions[2].min == 100, "the Foliax silo is built only on Foliax")
check(raw["rocket-silo"]["foliax-rocket-silo-PlanetsLib-muluna"].surface_conditions[1].min == 100,
	"its PlanetsLib copies too")
check(raw["rocket-silo"]["rocket-silo"].surface_conditions == nil, "the base silo is unchanged")
require("prototypes.balance.foliax.rocket_silo").data_final_fixes()
check(#silo.surface_conditions == 2, "a second run adds no condition")

require("prototypes.balance.foliax.arcane_infusion").data_final_fixes()
check(raw.recipe["iron-plate-arcane-infusion-epic"] == nil, "the epic-to-legendary step is gone")
check(#raw.technology["foliax-recipe-unlock"].effects == 0, "and so is its unlock")
local mixed = raw.technology["foliax-mixed-unlocks"].effects
check(#mixed == 2 and mixed[1].recipe == "iron-plate-arcane-infusion-rare"
	and mixed[2].recipe == "iron-plate-arcane-infusion-normal",
	"a research loses the unlocks of the removed steps and keeps the others in their order")
check(raw.recipe["iron-plate-arcane-infusion-rare"].results[1].quality_max == "epic", "infusion stops at epic")
check(raw.recipe["iron-plate-arcane-infusion-normal"].results[1].quality_change == 1, "lower steps stay")
for _, from in ipairs({"normal", "uncommon", "rare", "epic"}) do
	check(raw.recipe["automation-science-pack-arcane-infusion-" .. from] == nil, "science packs are not infused")
end
check(raw.recipe["electronic-circuit-arcane-infusion-normal"] ~= nil
	and raw.recipe["electronic-circuit-arcane-infusion-rare"].results[1].quality_max == "epic",
	"the ordinary parts Ribbonia researches with keep their infusion up to epic")
check(raw.recipe["electronic-circuit-arcane-infusion-epic"] == nil, "and lose the epic-to-legendary step")

raw = world()
raw.lab = nil
require("prototypes.balance.foliax.arcane_infusion").data_final_fixes()
check(raw.recipe["electronic-circuit-arcane-infusion-normal"] == nil and raw.recipe["iron-plate-arcane-infusion-normal"] ~= nil,
	"without the Ribbonia station the pass still runs")

raw = world()
rawset(_G, "mods", {})
require("prototypes.balance.foliax.belts").data_final_fixes()
require("prototypes.balance.foliax.rocket_silo").data_final_fixes()
require("prototypes.balance.foliax.arcane_infusion").data_final_fixes()
check(raw["transport-belt"]["foliax-transport-belt"].speed == 0.1875 and #raw.technology["foliax-belts"].effects == 2
	and raw.recipe["iron-plate-arcane-infusion-epic"] ~= nil and raw["rocket-silo"]["foliax-rocket-silo"].surface_conditions[2] == nil,
	"without Foliax nothing changes")

print("test_foliax_balance: ok")
