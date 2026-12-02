---@diagnostic disable: missing-fields, inject-field
-- Foliax's recycling exception must also cover Rigor Module's copies of scrap-recycling.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local fix = require("prototypes.fixes.foliax.rigor_scrap_recycling")

local function world(installed)
	logs = {}
	rawset(_G, "mods", installed and {foliax = "3.0.13", ["rigor-module"] = "2.0.1"} or {})
	local recipes = {
		["scrap-recycling"] = {name = "scrap-recycling"},
		["scrap-recycling__rigor_module_mod__10"] = {
			name = "scrap-recycling__rigor_module_mod__10",
			surface_conditions = {{property = "arcane-botany", max = 99}},
		},
		["scrap-recycling__rigor_module_mod__11"] = {
			name = "scrap-recycling__rigor_module_mod__11",
			surface_conditions = {
				{property = "arcane-botany", max = 99},
				{property = "gravity", min = 1},
			},
		},
		["other-recipe__rigor_module_mod__10"] = {
			name = "other-recipe__rigor_module_mod__10",
			surface_conditions = {{property = "arcane-botany", max = 99}},
		},
		["scrap-recycling__rigor_module_mod__12"] = {
			name = "scrap-recycling__rigor_module_mod__12",
			surface_conditions = {{property = "arcane-botany", max = 100}},
		},
	}
	rawset(_G, "data", {raw = {recipe = recipes}})
	return recipes
end

local recipes = world(true)
fix.data_final_fixes()
check(recipes["scrap-recycling__rigor_module_mod__10"].surface_conditions == nil,
	"the Foliax ban is removed from the Rigor copy")
local mixed = recipes["scrap-recycling__rigor_module_mod__11"].surface_conditions
check(#mixed == 1 and mixed[1].property == "gravity" and mixed[1].min == 1,
	"other surface restrictions on the copy stay")
check(recipes["other-recipe__rigor_module_mod__10"].surface_conditions[1].property == "arcane-botany",
	"other Rigor recipes stay unchanged")
check(recipes["scrap-recycling__rigor_module_mod__12"].surface_conditions[1].max == 100,
	"a different Foliax limit stays unchanged")
check(#logs == 2 and logs[1]:find("^razi%-protocol: ") and logs[2]:find("^razi%-protocol: "),
	"each changed copy gets one log line")

fix.data_final_fixes()
check(#logs == 2, "a second run changes nothing")

recipes = world(false)
fix.data_final_fixes()
check(recipes["scrap-recycling__rigor_module_mod__10"].surface_conditions[1].max == 99 and #logs == 0,
	"without the compatibility mods nothing changes")

print("test_mod_fixes_foliax_rigor_scrap_recycling: ok")
