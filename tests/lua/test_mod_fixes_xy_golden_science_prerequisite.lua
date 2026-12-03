---@diagnostic disable: missing-fields, inject-field
-- Restore Secretas discovery on Golden Science only when the XY compatibility patch removed it.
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

local fix = require("prototypes.fixes.xy-k2so-enhancements-nulls-fork.golden_science_prerequisite")

local function world(options)
	options = options or {}
	logs = {}
	local technologies = {
		["planet-discovery-secretas"] = {prerequisites = {}},
		["planet-discovery-frozeta"] = {prerequisites = {"planet-discovery-secretas"}},
		["planet-discovery-dea-dia"] = {prerequisites = {"planet-discovery-secretas"}},
		["golden-science-pack"] = {prerequisites = options.golden or {}},
	}
	if options.cycle then
		technologies["planet-discovery-secretas"].prerequisites = {"golden-science-pack"}
	end
	if options.missing_secretas then
		technologies["planet-discovery-secretas"] = nil
	end
	local installed = { ["xy-k2so-enhancements-nulls-fork"] = "0.8.6" }
	if options.frozeta then installed["frozeta-nuclear-winter"] = "1.12.9" end
	rawset(_G, "mods", installed)
	rawset(_G, "data", {raw = {technology = technologies}})
	return technologies
end

local technologies = world()
fix.data_final_fixes()
local golden = technologies["golden-science-pack"].prerequisites
check(#golden == 1 and golden[1] == "planet-discovery-secretas",
	"Golden Science requires Secretas when Frozeta Nuclear Winter is absent")
check(#technologies["planet-discovery-frozeta"].prerequisites == 1
	and technologies["planet-discovery-frozeta"].prerequisites[1] == "planet-discovery-secretas",
	"the Frozeta discovery chain stays unchanged")
check(#technologies["planet-discovery-dea-dia"].prerequisites == 1
	and technologies["planet-discovery-dea-dia"].prerequisites[1] == "planet-discovery-secretas",
	"the Dea Dia discovery chain stays unchanged")
check(#logs == 1 and logs[1]:find("^razi%-protocol: "), "the prerequisite is logged")

fix.data_final_fixes()
check(#golden == 1 and #logs == 1, "a second run adds no duplicate")

technologies = world({frozeta = true})
fix.data_final_fixes()
check(#technologies["golden-science-pack"].prerequisites == 0 and #logs == 0,
	"Frozeta Nuclear Winter keeps control of its technology")

technologies = world({cycle = true})
fix.data_final_fixes()
check(#technologies["golden-science-pack"].prerequisites == 0 and #logs == 1
	and logs[1]:find("cycle", 1, true), "a prerequisite cycle is skipped and logged")

technologies = world({missing_secretas = true})
fix.data_final_fixes()
check(#technologies["golden-science-pack"].prerequisites == 0 and #logs == 0,
	"a missing optional prerequisite is ignored")

print("test_mod_fixes_xy_golden_science_prerequisite: ok")
