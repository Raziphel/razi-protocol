package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function has_prerequisite(technology, name)
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if prerequisite == name then return true end
	end
	return false
end

local function make_world(options)
	options = options or {}
	local technologies = {
		["planet-discovery-ribbonia"] = {prerequisites = {}},
		["planet-discovery-muria"] = {prerequisites = {}},
		["planet-discovery-cubium"] = {prerequisites = {}},
		["planet-discovery-tenebris"] = {prerequisites = {}},
		["foliax-adv-beacon"] = {
			prerequisites = {"foliax-ecu"},
			effects = {
				{type = "unlock-recipe", recipe = "kr-singularity-beacon"},
			},
			unit = {count = 200, time = 45, ingredients = {{"automation-science-pack", 2}}},
		},
		["foliax-adv-assembler"] = {
			prerequisites = {"foliax-ecu"},
			effects = {
				{type = "unlock-recipe", recipe = "kr-ai-core"},
				{type = "unlock-recipe", recipe = "kr-advanced-assembling-machine"},
			},
			unit = {count = 300, time = 60, ingredients = {{"chemical-science-pack", 1}}},
		},
		["foliax-ecu"] = {
			prerequisites = {"foliax-imersium", "foliax-foundry"},
			effects = {
				{type = "unlock-recipe", recipe = "kr-energy-control-unit"},
				{type = "unlock-recipe", recipe = "kr-ai-core"},
			},
			unit = {count = 400, time = 60, ingredients = {{"space-science-pack", 1}}},
		},
		["foliax-imersium"] = {
			prerequisites = {},
			effects = {
				{type = "unlock-recipe", recipe = "kr-imersite-crystal"},
				{type = "unlock-recipe", recipe = "foliax-imersium-plate"},
			},
			unit = {count = 500, time = 60, ingredients = {{"space-science-pack", 1}}},
		},
		["foliax-adv-logistics"] = {
			prerequisites = {"foliax-ecu"},
			effects = {
				{type = "unlock-recipe", recipe = "kr-small-roboport"},
				{type = "unlock-recipe", recipe = "kr-big-roboport"},
			},
			unit = {count = 700, time = 60, ingredients = {{"space-science-pack", 1}}},
		},
		["foliax-adv-energy"] = {
			prerequisites = {"foliax-ecu"},
			effects = {{type = "unlock-recipe", recipe = "foliax-kr-energy-storage"}},
			unit = {count = 700, time = 60, ingredients = {{"space-science-pack", 1}}},
		},
		["foliax-adv-substation"] = {
			prerequisites = {"foliax-imersium"},
			effects = {{type = "unlock-recipe", recipe = "kr-superior-substation"}},
			unit = {count = 700, time = 60, ingredients = {{"space-science-pack", 1}}},
		},
		["foliax-adv-chemical"] = {
			prerequisites = {"foliax-imersium"},
			effects = {{type = "unlock-recipe", recipe = "foliax-ordinary-recipe"}},
			unit = {count = 600, time = 60, ingredients = {{"space-science-pack", 1}}},
		},
		["foliax-exodus"] = {prerequisites = {"foliax-ecu"}},
		["kr-singularity-beacon-research"] = {
			prerequisites = {},
			effects = {{type = "unlock-recipe", recipe = "kr-singularity-beacon"}},
			unit = {count = 100, time = 30, ingredients = {{"automation-science-pack", 1}}},
		},
	}
	local logs = {}
	rawset(_G, "data", {raw = {technology = technologies}})
	rawset(_G, "mods", options.no_mod and {} or {foliax = "3.0.13"})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	return {technologies = technologies, logs = logs}
end

local gates = require("prototypes.compatibility.foliax.chapter_gates")
local world = make_world()
local techs = world.technologies
local beacon_unit = techs["foliax-adv-beacon"].unit
local beacon_prerequisites = techs["foliax-adv-beacon"].prerequisites
gates.data_final_fixes()

check(has_prerequisite(techs["foliax-adv-beacon"], "planet-discovery-cubium"),
	"the singularity beacon technology follows Cubium")
check(has_prerequisite(techs["foliax-adv-beacon"], "planet-discovery-tenebris"),
	"the singularity beacon technology follows Tenebris")
check(not has_prerequisite(techs["foliax-adv-beacon"], "planet-discovery-ribbonia"),
	"the singularity beacon uses only its latest chapter gates")
check(has_prerequisite(techs["foliax-adv-assembler"], "planet-discovery-ribbonia"),
	"K2 chapter 2 buildings follow Ribbonia")
check(has_prerequisite(techs["foliax-adv-assembler"], "planet-discovery-muria"),
	"K2 chapter 2 buildings follow Muria")
check(not has_prerequisite(techs["foliax-ecu"], "planet-discovery-ribbonia"),
	"an ancestor of the Foliax exodus is not changed")
check(not has_prerequisite(techs["foliax-imersium"], "planet-discovery-ribbonia"),
	"an indirect ancestor of the Foliax exodus is not changed")
check(has_prerequisite(techs["foliax-adv-logistics"], "planet-discovery-ribbonia"),
	"K2 roboports follow Ribbonia")
check(has_prerequisite(techs["foliax-adv-energy"], "planet-discovery-ribbonia"),
	"the Foliax energy store follows Ribbonia")
check(has_prerequisite(techs["foliax-adv-substation"], "planet-discovery-muria"),
	"the superior substation follows Muria")
check(#techs["foliax-exodus"].prerequisites == 1
	and techs["foliax-exodus"].prerequisites[1] == "foliax-ecu",
	"the Foliax exodus prerequisite remains unchanged")
check(not has_prerequisite(techs["foliax-adv-chemical"], "planet-discovery-ribbonia"),
	"a Foliax technology without a listed recipe is unchanged")
check(not has_prerequisite(techs["kr-singularity-beacon-research"], "planet-discovery-cubium"),
	"a non-Foliax technology unlocking the same recipe is unchanged")
check(techs["foliax-adv-beacon"].unit == beacon_unit,
	"Foliax research unit remains the same table")
check(beacon_unit.count == 200 and beacon_unit.time == 45
	and beacon_unit.ingredients[1][1] == "automation-science-pack"
	and beacon_unit.ingredients[1][2] == 2,
	"Foliax research cost is unchanged")
check(techs["foliax-adv-beacon"].prerequisites[1] == beacon_prerequisites[1],
	"existing Foliax prerequisites are preserved")
local logged_exodus_skip = false
local logged_imersium_skip = false
for _, message in ipairs(world.logs) do
	logged_exodus_skip = logged_exodus_skip
		or string.find(message, "foliax-ecu skipped", 1, true) ~= nil
	logged_imersium_skip = logged_imersium_skip
		or string.find(message, "foliax-imersium skipped", 1, true) ~= nil
end
check(logged_exodus_skip, "the Foliax exodus ancestor skip is logged")
check(logged_imersium_skip, "the indirect Foliax exodus ancestor skip is logged")

gates.data_final_fixes()
check(#techs["foliax-adv-beacon"].prerequisites == 3,
	"running the compatibility pass twice does not duplicate chapter gates")

local vanilla = make_world({no_mod = true})
local original = vanilla.technologies["foliax-adv-beacon"].prerequisites
gates.data_final_fixes()
check(vanilla.technologies["foliax-adv-beacon"].prerequisites == original
	and #original == 1 and #vanilla.logs == 0,
	"without Foliax, its technology tree is unchanged")

print("test_foliax_chapter_gates: ok")
