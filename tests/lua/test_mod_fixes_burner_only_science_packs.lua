---@diagnostic disable: missing-fields, inject-field
-- A science pack that AAI Industry leaves to burner machines only must still have a machine on its surface.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local fix = require("prototypes.fixes.aai-industry.burner_only_science_packs")

-- Values from the pack dump of 07.12: Muluna's oxygen on burner machines, Bellicos' pack in space only, Tenebris'
-- pack and its burner copy at pressure 3000.
local function world(installed)
	logs = {}
	rawset(_G, "mods", installed and { ["aai-industry"] = "0.7.5" } or {})
	rawset(_G, "data", {raw = {
		["surface-property"] = {
			oxygen = {default_value = 21}, gravity = {default_value = 10}, pressure = {default_value = 1000},
		},
		planet = {
			nauvis = {surface_properties = {}},
			tenebris = {surface_properties = {pressure = 3000, oxygen = 0}},
		},
		surface = {
			["space-platform"] = {surface_properties = {gravity = 0, pressure = 0, oxygen = 0}},
		},
		["assembling-machine"] = {
			["burner-assembling-machine"] = {
				crafting_categories = {"crafting", "burner-crafting"},
				surface_conditions = {{property = "oxygen", min = 1}},
			},
			["bioluminescent-burner-assembling-machine"] = {
				crafting_categories = {"crafting", "burner-crafting"},
				surface_conditions = {{property = "pressure", min = 3000, max = 3000}},
			},
			["assembling-machine-2"] = {crafting_categories = {"crafting", "advanced-crafting"}},
		},
		recipe = {
			["space-logistic-science-pack"] = {
				categories = {"burner-crafting"}, surface_conditions = {{property = "gravity", max = 0.1}},
			},
			["bioluminescent-science-pack"] = {
				categories = {"burner-crafting"},
				surface_conditions = {{property = "pressure", min = 3000, max = 3000}},
			},
			["automation-science-pack"] = {categories = {"burner-crafting"}},
			["kr-space-research-data"] = {categories = {"burner-crafting"}, surface_conditions = {{property = "gravity", max = 0.1}}},
			["logistic-science-pack"] = {categories = {"burner-crafting", "advanced-crafting"},
				surface_conditions = {{property = "gravity", max = 0.1}}},
		},
	}})
	return data.raw.recipe
end

local recipes = world(false)
fix.data_final_fixes()
check(#recipes["space-logistic-science-pack"].categories == 1 and #logs == 0, "without AAI Industry nothing changes")

recipes = world(true)
fix.data_final_fixes()
local pack = assert(recipes["space-logistic-science-pack"].categories, "the pack keeps its categories")
check(#pack == 2 and pack[1] == "burner-crafting" and pack[2] == "advanced-crafting",
	"the lightweight science pack can be made by assemblers on a platform")
check(#recipes["bioluminescent-science-pack"].categories == 1,
	"a pack that a burner copy makes on its own surface stays burner-only")
check(#recipes["automation-science-pack"].categories == 1, "a pack with a burner machine on Nauvis stays burner-only")
check(#recipes["kr-space-research-data"].categories == 1, "a recipe without science-pack in its name is not touched")
check(#recipes["logistic-science-pack"].categories == 2, "a pack with another category is not touched")
check(#logs == 1 and logs[1]:find("^razi%-protocol: space%-logistic%-science%-pack"), "the change is logged")

fix.data_final_fixes()
check(#recipes["space-logistic-science-pack"].categories == 2 and #logs == 1, "a second run changes nothing")

print("test_mod_fixes_burner_only_science_packs: ok")
