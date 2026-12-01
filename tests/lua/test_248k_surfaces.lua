package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function count_conditions(conditions, property)
	local count = 0
	for _, condition in pairs(conditions or {}) do
		if condition.property == property then
			count = count + 1
		end
	end
	return count
end

local function find_condition(conditions, property)
	for _, condition in pairs(conditions or {}) do
		if condition.property == property then
			return condition
		end
	end
end

local function make_world(options)
	options = options or {}
	local planets = {}
	if not options.no_planet then
		planets.nauvis = {
			surface_properties = options.no_planet_str and {} or { ["planet-str"] = 126896796164462 },
		}
	end
	local raw = {
		planet = planets,
		["assembling-machine"] = {
			el_purifier = {
				crafting_categories = { "el_purifier_category" },
				surface_conditions = { { property = "pressure", min = 5 } },
			},
			["bioluminescent-el_purifier"] = { crafting_categories = { "el_purifier_category" } },
			["harene-infused-el_purifier"] = {
				crafting_categories = { "el_purifier_category" },
				surface_conditions = { { property = "pressure", min = 1 } },
			},
			unrelated_assembler = { crafting_categories = { "crafting" } },
		},
		recipe = {
			["gr_white_hole_cycle_iron-plate_recipe"] = { enabled = true, hidden = false },
			gr_white = { enabled = false, hidden = false },
			gr_white_hole = { enabled = true, hidden = false },
		},
		technology = {
			gr_charger_tech = { prerequisites = options.data_gate_cycle and { "gr_data_tech" } or {} },
			gr_white_hole_tech = { hidden = false, prerequisites = { "gr_charger_tech" } },
			gr_black_hole_tech = { prerequisites = {} },
			gr_data_tech = { prerequisites = { "gr_white_hole_tech", "gr_black_hole_tech" } },
			first = { effects = {
				{ type = "unlock-recipe", recipe = "gr_white_hole_cycle_iron-plate_recipe" },
				{ type = "change-recipe-productivity", recipe = "gr_white_hole_cycle_iron-plate_recipe", change = 0.1 },
				{ type = "unlock-recipe", recipe = "gr_white" },
				{ type = "change-recipe-productivity", recipe = "gr_white", change = 0.1 },
				{ type = "unlock-space-location", space_location = "nauvis" },
			} },
			second = { effects = {
				{ type = "unlock-recipe", recipe = "gr_white_hole_cycle_iron-plate_recipe" },
			} },
		},
	}
	local logs = {}
	rawset(_G, "data", { raw = raw })
	rawset(_G, "mods", options.no_mod and {} or { ["248k-Redux"] = "2.1.51" })
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	package.loaded["prototypes.compatibility.248k-Redux.purifier_nauvis"] = nil
	package.loaded["prototypes.compatibility.248k-Redux.white_hole"] = nil
	return { raw = raw, logs = logs }
end

local purifier = require("prototypes.compatibility.248k-Redux.purifier_nauvis")
local white_hole = require("prototypes.compatibility.248k-Redux.white_hole")

-- Purifier machines receive Nauvis's exact planet-str and keep other conditions.
local world = make_world()
purifier.data_final_fixes()
local machines = world.raw["assembling-machine"]
local el_condition = find_condition(machines.el_purifier.surface_conditions, "planet-str")
check(el_condition and el_condition.min == 126896796164462 and el_condition.max == 126896796164462,
	"el_purifier is restricted to Nauvis")
check(count_conditions(machines.el_purifier.surface_conditions, "pressure") == 1, "existing purifier conditions stay")
check(find_condition(machines["harene-infused-el_purifier"].surface_conditions, "planet-str") ~= nil,
	"harene purifier copy is restricted to Nauvis")
check(find_condition(machines["bioluminescent-el_purifier"].surface_conditions, "planet-str") ~= nil,
	"bioluminescent purifier copy is restricted to Nauvis")
check(count_conditions(machines.unrelated_assembler.surface_conditions, "planet-str") == 0,
	"assembler without the purifier category is unchanged")
purifier.data_final_fixes()
for _, name in ipairs({ "el_purifier", "bioluminescent-el_purifier", "harene-infused-el_purifier" }) do
	check(count_conditions(machines[name].surface_conditions, "planet-str") == 1, name .. " has one Nauvis condition")
end

-- Without a Nauvis planet-str, leave the purifier prototypes untouched.
world = make_world({ no_planet_str = true })
purifier.data_final_fixes()
check(count_conditions(world.raw["assembling-machine"].el_purifier.surface_conditions, "planet-str") == 0,
	"purifiers stay unchanged when Nauvis has no planet-str")
check(world.logs[1] == "razi-protocol: 248k: purifiers left as is, Nauvis has no planet-str",
	"missing Nauvis planet-str is logged")
world = make_world({ no_planet = true })
purifier.data_final_fixes()
check(count_conditions(world.raw["assembling-machine"].el_purifier.surface_conditions, "planet-str") == 0,
	"purifiers stay unchanged when Nauvis is absent")

-- Remove every generated white-hole cycle recipe and its technology effects.
world = make_world()
white_hole.data_final_fixes()
local recipes = world.raw.recipe
check(recipes["gr_white_hole_cycle_iron-plate_recipe"] == nil,
	"white-hole cycle recipe is removed")
check(recipes.gr_white_hole.hidden == true, "the white-hole recipe is hidden")
check(world.raw.technology.gr_white_hole_tech.hidden == true, "the white-hole technology is hidden")
check(world.raw.technology.gr_data_tech.prerequisites[1] == "gr_charger_tech"
	and world.raw.technology.gr_data_tech.prerequisites[2] == "gr_black_hole_tech",
	"data research follows the white-hole technology's charger prerequisite")
check(recipes.gr_white.enabled == false and recipes.gr_white.hidden == false, "gr_white recipe stays unchanged")
local first_effects = world.raw.technology.first.effects
check(#first_effects == 3 and first_effects[1].recipe == "gr_white"
	and first_effects[2].recipe == "gr_white"
	and first_effects[2].type == "change-recipe-productivity"
	and first_effects[3].type == "unlock-space-location", "only effects for the removed recipe are removed")
check(#world.raw.technology.second.effects == 0, "cycle effects are removed from every technology")
check(world.logs[1] == "razi-protocol: 248k: removed 1 white-hole cycle recipes and 3 technology effects",
	"white-hole recipe and technology-effect counts are logged")
check(world.logs[2] == "razi-protocol: 248k: gr_white_hole_tech hidden"
	and world.logs[3] == "razi-protocol: 248k: gr_white_hole recipe hidden"
	and world.logs[4] == "razi-protocol: 248k: gr_data_tech replaced gr_white_hole_tech with gr_charger_tech",
	"each white-hole prototype and prerequisite change is logged")

world = make_world({ data_gate_cycle = true })
white_hole.data_final_fixes()
check(world.raw.technology.gr_data_tech.prerequisites[1] == "gr_white_hole_tech",
	"a cyclic charger replacement leaves the original data prerequisite")

-- Both 248k compatibility passes are inert when 248k is absent.
world = make_world({ no_mod = true })
purifier.data_final_fixes()
white_hole.data_final_fixes()
check(count_conditions(world.raw["assembling-machine"].el_purifier.surface_conditions, "planet-str") == 0,
	"no-mod purifier stays unchanged")
local no_mod_recipes = world.raw.recipe
local no_mod_effects = world.raw.technology.first.effects
check(no_mod_recipes["gr_white_hole_cycle_iron-plate_recipe"].enabled == true
	and no_mod_recipes["gr_white_hole_cycle_iron-plate_recipe"].hidden == false,
	"no-mod white-hole recipe stays unchanged")
check(no_mod_recipes.gr_white_hole.hidden == false and world.raw.technology.gr_white_hole_tech.hidden == false
	and world.raw.technology.gr_data_tech.prerequisites[1] == "gr_white_hole_tech",
	"no-mod white-hole prototypes and prerequisites stay unchanged")
check(#no_mod_effects == 5 and #world.logs == 0,
	"no-mod technology effects and logs stay unchanged")

print("test_248k_surfaces: ok")
