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
		'require("prototypes.technology.gates.promethium_prerequisites").data_final_fixes()',
		'require("prototypes.technology.gates.material_gates").data_final_fixes()',
		'require("prototypes.compatibility.Cold_biters.research_home").data_final_fixes()',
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
		'require("prototypes.fixes.panglia_planet.inserter_surface_conditions")',
		'require("prototypes.fixes.planet-rabbasca.ears_hidden_originals")',
		'require("prototypes.fixes.planet-muluna.burner_roboport_pressure")',
		'require("prototypes.fixes.Solar-Halo.foundation_layer")',
		'require("prototypes.fixes.bzsilicon.silica_yield")',
		'require("prototypes.fixes.maraxsis.tile_rules")',
		'require("prototypes.fixes.common.furnace_result_slots")',
	},
}

for path, wanted in pairs(calls) do
	local lines = code_lines(path)
	for _, call in ipairs(wanted) do
		check(lines[call], path .. " must run " .. call)
	end
end

print("test_module_wiring: ok")
