package.path = "./?.lua;./?/init.lua;" .. package.path

---@param ok boolean
---@param message string
local function check(ok, message)
	if not ok then error(message, 2) end
end

---@param conditions table|nil
---@param property string
local function condition(conditions, property)
	for _, value in pairs(conditions or {}) do
		if value.property == property then return value end
	end
	return nil
end

---@param nuclear_steps boolean
local function make_world(nuclear_steps)
	local radiation = {property = "cerys-ambient-radiation", max = 50}
	local raw = {
		["surface-property"] = { ["cerys-ambient-radiation"] = {name = "cerys-ambient-radiation"} },
		["straight-rail"] = {
			["straight-rail"] = {name = "straight-rail", surface_conditions = {{property = "gravity", min = 100}, radiation},
				tile_buildability_rules = {{colliding_tiles = {layers = {forbid_space_train = true}}}}},
			["straight-rail-minimal"] = {name = "straight-rail-minimal", surface_conditions = {{property = "gravity", min = 0.1}}},
			["itaverax-straight-rail"] = {name = "itaverax-straight-rail", surface_conditions = {{property = "pressure", max = 300000}}},
		},
		["half-diagonal-rail"] = {
			["half-diagonal-rail"] = {name = "half-diagonal-rail", surface_conditions = {radiation}},
			["half-diagonal-rail-minimal"] = {name = "half-diagonal-rail-minimal", surface_conditions = {}},
			["itaverax-half-diagonal-rail"] = {name = "itaverax-half-diagonal-rail", surface_conditions = {{property = "pressure", max = 300000}}},
		},
		["curved-rail-a"] = {
			["curved-rail-a"] = {name = "curved-rail-a", surface_conditions = {radiation}},
			["curved-rail-a-minimal"] = {name = "curved-rail-a-minimal", surface_conditions = {}},
			["itaverax-curved-rail-a"] = {name = "itaverax-curved-rail-a", surface_conditions = {{property = "pressure", max = 300000}}},
		},
		["curved-rail-b"] = {
			["curved-rail-b"] = {name = "curved-rail-b", surface_conditions = {radiation}},
			["curved-rail-b-minimal"] = {name = "curved-rail-b-minimal", surface_conditions = {}},
			["itaverax-curved-rail-b"] = {name = "itaverax-curved-rail-b", surface_conditions = {{property = "pressure", max = 300000}}},
		},
		["elevated-straight-rail"] = {
			["elevated-straight-rail"] = {name = "elevated-straight-rail", surface_conditions = {{property = "gravity", min = 1}}},
			["elevated-straight-rail-minimal"] = {name = "elevated-straight-rail-minimal", surface_conditions = {{property = "gravity", min = 0.1}}},
		},
		["rail-ramp"] = {
			["rail-ramp"] = {name = "rail-ramp", surface_conditions = {{property = "gravity", min = 1}}},
			["rail-ramp-minimal"] = {name = "rail-ramp-minimal", surface_conditions = {{property = "gravity", min = 0.1}}},
		},
	}
	local logs = {}
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", {
		["minimalist-rails"] = "2.0.9",
		["nuclear-steps"] = nuclear_steps and "0.4.4" or nil,
	})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	package.loaded["prototypes.fixes.common.variant_surface_conditions"] = nil
	local variants = require("prototypes.fixes.common.variant_surface_conditions")
	variants.sync_minimal_rails()
	variants.sync_itaverax_rails()
	return raw, logs
end

local nuclear, nuclear_logs = make_world(true)
local minimal = nuclear["straight-rail"]["straight-rail-minimal"]
check(condition(minimal.surface_conditions, "cerys-ambient-radiation").max == 50,
	"minimal rails take the vanilla Cerys condition with Nuclear Steps")
check(minimal.tile_buildability_rules and minimal.tile_buildability_rules[1].colliding_tiles.layers.forbid_space_train == true,
	"minimal rails keep the Nuclear Steps foundation rule from vanilla")
check(condition(nuclear["elevated-straight-rail"]["elevated-straight-rail-minimal"].surface_conditions, "gravity").min == 1,
	"elevated minimalist rails sync with their base when Nuclear Steps is installed")
check(condition(nuclear["rail-ramp"]["rail-ramp-minimal"].surface_conditions, "gravity").min == 1,
	"minimalist rail ramps sync with their base when Nuclear Steps is installed")
for _, name in ipairs({"itaverax-straight-rail", "itaverax-half-diagonal-rail", "itaverax-curved-rail-a", "itaverax-curved-rail-b"}) do
	local rail_type = name == "itaverax-straight-rail" and "straight-rail"
		or name == "itaverax-half-diagonal-rail" and "half-diagonal-rail"
		or name == "itaverax-curved-rail-a" and "curved-rail-a" or "curved-rail-b"
	check(condition(nuclear[rail_type][name].surface_conditions, "cerys-ambient-radiation") ~= nil,
		name .. " takes the Cerys condition from vanilla with Nuclear Steps")
	check(condition(nuclear[rail_type][name].surface_conditions, "pressure").max == 300000,
		name .. " keeps its own pressure condition")
	check(condition(nuclear[rail_type][name].surface_conditions, "gravity") == nil,
		name .. " does not copy unrelated vanilla surface conditions")
end

local logged_before = #nuclear_logs
require("prototypes.fixes.common.variant_surface_conditions").sync_itaverax_rails()
for _, rail_type in ipairs({"straight-rail", "half-diagonal-rail", "curved-rail-a", "curved-rail-b"}) do
	local radiation_conditions = 0
	local rail = assert(nuclear[rail_type]["itaverax-" .. rail_type])
	for _, value in pairs(rail.surface_conditions) do
		if value.property == "cerys-ambient-radiation" then radiation_conditions = radiation_conditions + 1 end
	end
	check(radiation_conditions == 1, "a second run adds no other radiation condition to itaverax-" .. rail_type)
end
check(#nuclear_logs == logged_before, "a second run of the Itaverax rails logs nothing")

local without_nuclear = make_world(false)
check(condition(without_nuclear["straight-rail"]["straight-rail-minimal"].surface_conditions, "cerys-ambient-radiation").max == 50,
	"minimal rails still copy their base conditions without Nuclear Steps")
check(condition(without_nuclear["elevated-straight-rail"]["elevated-straight-rail-minimal"].surface_conditions, "gravity").min == 1,
	"elevated minimalist rails sync without Nuclear Steps")
check(condition(without_nuclear["straight-rail"]["itaverax-straight-rail"].surface_conditions, "cerys-ambient-radiation") == nil,
	"Itaverax rails keep their original conditions without Nuclear Steps")

local function panglia_fixture()
	local base = {name = "return-inserter", surface_conditions = {{property = "pressure", min = 10}}}
	local copy = {name = "return-inserter_panglia_fast_version", surface_conditions = {{property = "gravity", min = 0.1}}}
	local delayed = {name = "harene-infused-return-inserter", surface_conditions = {}}
	local delayed_copy = {name = "harene-infused-return-inserter_panglia_fast_version", surface_conditions = {}}
	local raw = {inserter = {[base.name] = base, [copy.name] = copy,
		[delayed.name] = delayed, [delayed_copy.name] = delayed_copy,
		["missing_panglia_fast_version"] = {name = "missing_panglia_fast_version", surface_conditions = {}}}}
	rawset(_G, "data", {raw = raw})
	package.loaded["prototypes.fixes.common.variant_surface_conditions"] = nil
	return raw, require("prototypes.fixes.common.variant_surface_conditions")
end

local panglia, panglia_sync = panglia_fixture()
panglia_sync.sync_panglia_inserters()
check(condition(panglia.inserter["return-inserter_panglia_fast_version"].surface_conditions, "gravity").min == 0.1
	and condition(panglia.inserter["return-inserter_panglia_fast_version"].surface_conditions, "pressure").min == 10,
	"Panglia copies take base conditions and keep their own unrelated conditions")
check(#panglia.inserter.missing_panglia_fast_version.surface_conditions == 0,
	"a Panglia copy without a base is unchanged")
panglia.inserter["harene-infused-return-inserter"].surface_conditions = {{property = "rubia-limit", max = 1}}
panglia_sync.sync_panglia_inserters()
check(condition(panglia.inserter["harene-infused-return-inserter_panglia_fast_version"].surface_conditions, "rubia-limit").max == 1,
	"the E.A.R.S. Panglia copy takes the later fixed base conditions on its second pass")

local integration = assert(io.open("data-final-fixes.lua", "r"))
local source = integration:read("*a")
integration:close()
local minimal_at = assert(source:find('require("prototypes.fixes.common.variant_surface_conditions").sync_minimal_rails()', 1, true))
local itaverax_at = assert(source:find('require("prototypes.fixes.common.variant_surface_conditions").sync_itaverax_rails()', 1, true))
check(itaverax_at > minimal_at, "Itaverax rails sync immediately after minimalist rails")
check(not source:find("nuclear%-steps%.space_trains"), "Razi no longer loads the Nuclear Steps train workaround")

local panglia_base = {name = "return-inserter", surface_conditions = {{property = "pressure", min = 10}}}
local panglia_copy = {name = "return-inserter_panglia_fast_version", surface_conditions = {{property = "gravity", min = 0.1}}}
rawset(_G, "data", {raw = {inserter = {
	[panglia_base.name] = panglia_base, [panglia_copy.name] = panglia_copy,
}}})
package.loaded["prototypes.fixes.panglia_planet.inserter_surface_conditions"] = nil
require("prototypes.fixes.panglia_planet.inserter_surface_conditions").data_final_fixes()
check(condition(panglia_copy.surface_conditions, "pressure").min == 10
	and condition(panglia_copy.surface_conditions, "gravity").min == 0.1,
	"Panglia data-final-fixes synchronizes inserter surface conditions")

print("variant surface conditions: minimalist and Itaverax rails passed")
