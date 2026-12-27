-- A stage file loads each of these modules with one line, and their own tests require them directly, so a removed or
-- commented-out line would pass those tests. This reads the stage files instead of running them.
--   lua5.2 tests/lua/test_module_wiring.lua
local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

-- The lines of a file as a set, without comments, indentation and the comma after a list entry.
local function code_lines(path)
	local file = assert(io.open(path, "r"))
	local source = file:read("*a")
	file:close()
	local lines = {}
	for line in source:gsub("%-%-%[%[.-%]%]", ""):gmatch("[^\n]+") do
		local code = line:gsub("%-%-.*$", ""):match("^%s*(.-),?%s*$")
		lines[code] = true
	end
	return lines
end

local calls = {
	["control.lua"] = {
		'require("scripts.convergence.remote").register()',
	},
	["data-final-fixes.lua"] = {
		'require("prototypes.fixes.maraxsis.submarine_toolbelt").data_final_fixes()',
		'require("prototypes.balance.exotic-space-industries-razi.advanced_bots").data_final_fixes()',
		'require("prototypes.balance.bellicos-and-aegis.beryllium_ammo").data_final_fixes()',
		'require("prototypes.fixes.init").data_final_fixes()',
		'require("prototypes.fixes.common.variant_surface_conditions").sync_itaverax_rails()',
		'require("prototypes.balance.corrundum.infinite_research").data_final_fixes()',
		'require("prototypes.technology.gates.route_gates").data_final_fixes()',
		'require("prototypes.technology.gates.promethium_prerequisites").data_final_fixes()',
		'require("prototypes.technology.gates.material_gates").data_final_fixes()',
		'require("prototypes.compatibility.Cold_biters.research_home").data_final_fixes()',
		'require("prototypes.fixes.common.stale_recycling").data_final_fixes()',
		'require("prototypes.compatibility.Igrys.enhanced_recipes").data_final_fixes()',
	},
	-- entries of the list of repairs
	["prototypes/fixes/init.lua"] = {
		'require("prototypes.fixes.moon-eneas.recycling_enabled")',
		'require("prototypes.fixes.Crystalline-Library.vaterite_prerequisite")',
		'require("prototypes.fixes.lignumis.stromatolite_unlock")',
		'require("prototypes.fixes.exotic-space-industries-razi.dark_age_pack_unlock")',
		'require("prototypes.fixes.PlanetAthos.stone_crushing")',
		'require("prototypes.fixes.lignumis.early_bullet_upgrades")',
		'require("prototypes.fixes.xy-k2so-enhancements-nulls-fork.golden_science_prerequisite")',
		'require("prototypes.fixes.panglia_planet.inserter_surface_conditions")',
		'require("prototypes.fixes.planet-rabbasca.ears_hidden_originals")',
		'require("prototypes.fixes.planet-muluna.burner_roboport_pressure")',
		'require("prototypes.fixes.Solar-Halo.foundation_layer")',
		'require("prototypes.fixes.bzsilicon.silica_yield")',
		'require("prototypes.fixes.maraxsis.tile_rules")',
		'require("prototypes.fixes.common.furnace_result_slots")',
		'require("prototypes.fixes.common.upgrade_loops")',
	},
}

for path, wanted in pairs(calls) do
	local lines = code_lines(path)
	for _, call in ipairs(wanted) do
		check(lines[call], path .. " must run " .. call)
	end
end

local function source(path)
	local file = assert(io.open(path, "r"))
	local contents = file:read("*a")
	file:close()
	return contents
end

local function before(path, first, second, message)
	local contents = source(path)
	local first_at = assert(contents:find(first, 1, true), "missing " .. first)
	local second_at = assert(contents:find(second, 1, true), "missing " .. second)
	check(first_at < second_at, message)
end

before("data-final-fixes.lua",
	'require("prototypes.technology.gates.planet_arrival_pacing").data_final_fixes()',
	'require("prototypes.technology.gates.route_gates").data_final_fixes()',
	"route gates run after the arrival pacing passes")
before("data-final-fixes.lua",
	'require("prototypes.fixes.common.stale_recycling").data_final_fixes()',
	'require("prototypes.compatibility.space-route-overlay.library").data_final_fixes()',
	"stale recycling runs after the recipe-changing passes")
before("data-final-fixes.lua",
	'require("prototypes.difficulty.save_settings").data_final_fixes()',
	'require("prototypes.fixes.common.stale_recycling").data_final_fixes()',
	"stale recycling runs after the final recipe balance pass")
before("data-final-fixes.lua",
	'require("prototypes.compatibility.Igrys.enhanced_recipes").data_final_fixes()',
	'require("prototypes.ui.distinct_icons.init").data_final_fixes()',
	"Igrys recipes are repaired before queue icons read their products")
before("prototypes/fixes/init.lua",
	'require("prototypes.fixes.xy-k2so-enhancements-nulls-fork.upgrade_chain")',
	'require("prototypes.fixes.lane-balancers.hidden_splitters")',
	"upgrade links are prepared before hidden splitter repair")
before("prototypes/fixes/init.lua",
	'require("prototypes.fixes.lane-balancers.hidden_splitters")',
	'require("prototypes.fixes.common.upgrade_loops")',
	"upgrade loops are cut after hidden splitter links are settled")

print("test_module_wiring: ok")
