---@diagnostic disable: missing-fields
-- Muluna's dynamic interstellar science unlock is disabled by the compatibility gate.
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local gate = require("prototypes.compatibility.planet-muluna.nanofoamed_polymers_gate")

local function install(raw)
	support.logs = {}
	rawset(_G, "data", {raw = raw})
	return raw
end

local raw = install({
	["mod-data"] = {
		["muluna-interstellar-science-pack-conditions"] = {
			data = {required_science_packs = 2},
		},
	},
})
gate.data_final_fixes()
local conditions = raw["mod-data"]["muluna-interstellar-science-pack-conditions"].data
check(conditions.required_science_packs == 0, "Muluna's dynamic unlock is disabled")
check(#support.logs == 1 and support.logs[1]:find("^razi%-protocol: "), "The change is logged once")
gate.data_final_fixes()
check(conditions.required_science_packs == 0 and #support.logs == 1, "A second run changes nothing")

raw = install({})
gate.data_final_fixes()
check(next(raw) == nil and #support.logs == 0, "Missing Muluna mod-data passes without changes")

print("Muluna nanofoamed polymers gate: ok")
