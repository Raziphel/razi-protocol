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

local fix = require("prototypes.compatibility.nuclear-steps.impossible_discoveries")

local function world(installed)
	logs = {}
	local technologies = {
		["planet-discovery-white-hole"] = {
			unit = {ingredients = {{"automation-science-pack", 1}, {"impossible-science-pack", 1}}},
		},
		["planet-discovery-gargante-black-hole"] = {
			unit = {ingredients = {{name = "impossible-science-pack", amount = 1}}},
		},
		["planet-discovery-researchable"] = {unit = {ingredients = {{"space-science-pack", 1}}}},
		["planet-discovery-already-hidden"] = {
			hidden = true,
			unit = {ingredients = {{"impossible-science-pack", 1}}},
		},
	}
	rawset(_G, "mods", installed and {["nuclear-steps"] = "0.4.1"} or {})
	rawset(_G, "data", {raw = {technology = technologies}})
	return technologies
end

local technologies = world(true)
fix.data_final_fixes()
check(technologies["planet-discovery-white-hole"].hidden, "white-hole discovery is hidden")
check(technologies["planet-discovery-gargante-black-hole"].hidden,
	"gargante black-hole discovery is hidden")
check(not technologies["planet-discovery-researchable"].hidden, "researchable discovery stays visible")
check(technologies["planet-discovery-already-hidden"].hidden, "already hidden discovery stays hidden")
check(#logs == 2, "each hidden discovery is logged")

fix.data_final_fixes()
check(#logs == 2, "the fix is idempotent")

technologies = world(false)
fix.data_final_fixes()
check(not technologies["planet-discovery-white-hole"].hidden, "without Nuclear Steps nothing changes")
check(#logs == 0, "without Nuclear Steps nothing is logged")

print("test_nuclear_steps_impossible_discoveries: ok")
