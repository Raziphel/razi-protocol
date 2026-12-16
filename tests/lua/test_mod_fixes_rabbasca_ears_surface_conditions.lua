---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The E.A.R.S. variants of Rabbasca take the final surface conditions of their bases.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local fix = require("prototypes.fixes.planet-rabbasca.ears_surface_conditions")

local function conditions_of(prototype)
	local result = {}
	for _, condition in ipairs(prototype.surface_conditions or {}) do
		result[condition.property] = condition
	end
	return result
end

-- Rabbasca copied the machines before Exotic Space Industries limited them to Gaia.
local function world()
	logs = {}
	local machines = {
		["ei-resonance-synthesizer"] = {name = "ei-resonance-synthesizer", surface_conditions = {
			{property = "pressure", min = 2000, max = 2000}, {property = "solar-power", max = 0}}},
		["harene-infused-ei-resonance-synthesizer"] = {name = "harene-infused-ei-resonance-synthesizer",
			factoriopedia_alternative = "ei-resonance-synthesizer",
			surface_conditions = {{property = "harenic-energy-signatures", min = 0.1}}},
		["ei-fusion-reactor"] = {name = "ei-fusion-reactor", surface_conditions = {{property = "pressure", max = 50000}}},
		["harene-infused-ei-fusion-reactor"] = {name = "harene-infused-ei-fusion-reactor",
			factoriopedia_alternative = "ei-fusion-reactor"},
		["assembling-machine-1"] = {name = "assembling-machine-1"},
		["harene-infused-assembling-machine-1"] = {name = "harene-infused-assembling-machine-1",
			factoriopedia_alternative = "assembling-machine-1"},
		-- a machine of another mod that only shares the prefix
		["harene-infused-orphan"] = {name = "harene-infused-orphan"},
		orphan = {name = "orphan", surface_conditions = {{property = "gravity", min = 1}}},
	}
	local beacons = {
		["ei-warp-beacon"] = {name = "ei-warp-beacon", surface_conditions = {{property = "pressure", min = 2000, max = 2000}}},
		["harene-infused-ei-warp-beacon"] = {name = "harene-infused-ei-warp-beacon",
			factoriopedia_alternative = "ei-warp-beacon", surface_conditions = {{property = "pressure", min = 1000}}},
	}
	-- rigor-module copied the E.A.R.S. recycler before the variant took the Ribbonia ban of the recycler
	machines["harene-infused-recycler__rigor-module"] = {name = "harene-infused-recycler__rigor-module",
		factoriopedia_alternative = "recycler", surface_conditions = {{property = "harenic-energy-signatures", min = 0.1}}}
	machines["harene-infused-stone-furnace__rigor-module"] = {name = "harene-infused-stone-furnace__rigor-module",
		factoriopedia_alternative = "other"}
	local furnaces = {
		recycler = {name = "recycler", surface_conditions = {{property = "mad-ai", max = 0}}},
		["harene-infused-recycler"] = {name = "harene-infused-recycler", factoriopedia_alternative = "recycler",
			surface_conditions = {{property = "harenic-energy-signatures", min = 0.1}}},
		["stone-furnace"] = {name = "stone-furnace", surface_conditions = {{property = "gravity", min = 1}}},
		["harene-infused-stone-furnace"] = {name = "harene-infused-stone-furnace",
			factoriopedia_alternative = "stone-furnace"},
	}
	rawset(_G, "data", {raw = {["assembling-machine"] = machines, beacon = beacons, furnace = furnaces}})
	return machines, beacons
end

local machines, beacons = world()
fix.data_final_fixes()

local synthesizer = conditions_of(machines["harene-infused-ei-resonance-synthesizer"])
check(synthesizer.pressure and synthesizer.pressure.min == 2000 and synthesizer.pressure.max == 2000,
	"the variant takes the pressure of the synthesizer")
check(synthesizer["solar-power"] and synthesizer["solar-power"].max == 0, "the variant takes the solar power limit")
check(synthesizer["harenic-energy-signatures"] and synthesizer["harenic-energy-signatures"].min == 0.1,
	"the harene threshold of the variant stays")
check(machines["harene-infused-ei-resonance-synthesizer"].surface_conditions[1]
	~= machines["ei-resonance-synthesizer"].surface_conditions[1], "the variant gets its own conditions")

local reactor = conditions_of(machines["harene-infused-ei-fusion-reactor"])
check(reactor.pressure and reactor.pressure.max == 50000, "a variant without conditions takes those of its base")

local beacon = conditions_of(beacons["harene-infused-ei-warp-beacon"])
check(beacon.pressure.min == 2000 and beacon.pressure.max == 2000, "a condition on the same property is replaced")
check(#beacons["harene-infused-ei-warp-beacon"].surface_conditions == 1, "the replaced condition is not kept twice")

local rigor_recycler = conditions_of(machines["harene-infused-recycler__rigor-module"])
check(rigor_recycler["mad-ai"] and rigor_recycler["mad-ai"].max == 0,
	"the rigor copy of a variant takes the conditions its variant took from the base")
check(rigor_recycler["harenic-energy-signatures"] and rigor_recycler["harenic-energy-signatures"].min == 0.1,
	"the harene threshold of the rigor copy stays")
check(machines["harene-infused-stone-furnace__rigor-module"].surface_conditions == nil,
	"a rigor copy of another machine stays")

check(machines["harene-infused-assembling-machine-1"].surface_conditions == nil, "a base without conditions changes nothing")
check(machines["harene-infused-orphan"].surface_conditions == nil, "a prototype that only shares the prefix stays")
check(#logs == 6, "every change is logged")

-- Running twice changes nothing.
fix.data_final_fixes()
check(#logs == 6, "nothing more is logged")

-- Without prototypes nothing fails.
rawset(_G, "data", {raw = {}})
fix.data_final_fixes()

print("ok")
