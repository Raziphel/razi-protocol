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

local fix = require("prototypes.compatibility.248k-Redux.machine_prerequisites")

local function world(installed)
	logs = {}
	local technologies = {
		["automation-2"] = {prerequisites = {"automation-1"}},
		["automation-1"] = {prerequisites = {}},
		["oil-processing"] = {prerequisites = {}},
		["alk-stage"] = {prerequisites = {"automation-2"}},
		["el_ALK_tech"] = {prerequisites = {"alk-stage"}},
		["el_kerosene_tech"] = {prerequisites = {}},
		["another-tech"] = {prerequisites = {}},
	}
	rawset(_G, "mods", installed and {["248k-Redux"] = "2.1.51"} or {})
	rawset(_G, "data", {raw = {technology = technologies}})
	return technologies
end

local technologies = world(true)
fix.data_final_fixes()
check(#technologies["el_ALK_tech"].prerequisites == 1,
	"automation-2 already in the ancestor chain is not duplicated")
check(#technologies["el_kerosene_tech"].prerequisites == 1
	and technologies["el_kerosene_tech"].prerequisites[1] == "oil-processing",
	"kerosene technology requires oil processing")
check(#logs == 1, "the added prerequisite is logged")

fix.data_final_fixes()
check(#logs == 1, "the prerequisite is added only once")

technologies = world(false)
fix.data_final_fixes()
check(#technologies["el_kerosene_tech"].prerequisites == 0, "without 248k nothing changes")
check(#logs == 0, "without 248k nothing is logged")

print("test_248k_machine_prerequisites: ok")
