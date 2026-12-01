---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The E.A.R.S. variants of labs take the final inputs of their labs.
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

local fix = require("prototypes.fixes.planet-rabbasca.ears_lab_inputs")

-- Rabbasca copied the biolab before the system cards and another pack were added to it.
local function world()
	logs = {}
	local labs = {
		biolab = {name = "biolab", inputs = {"automation-science-pack", "calidus-tech-card", "pelagos-science-pack"}},
		["harene-infused-biolab"] = {name = "harene-infused-biolab", factoriopedia_alternative = "biolab",
			inputs = {"automation-science-pack"}},
		lab = {name = "lab", inputs = {"automation-science-pack"}},
		["harene-infused-lab"] = {name = "harene-infused-lab", factoriopedia_alternative = "lab",
			inputs = {"automation-science-pack"}},
		-- a lab of another mod that only shares the prefix
		["harene-infused-orphan"] = {name = "harene-infused-orphan", inputs = {"x"}},
		orphan = {name = "orphan", inputs = {"y"}},
	}
	rawset(_G, "data", {raw = {lab = labs}})
	return labs
end

local labs = world()
fix.data_final_fixes()
local inputs = labs["harene-infused-biolab"].inputs
check(table.concat(inputs, ",") == "automation-science-pack,calidus-tech-card,pelagos-science-pack",
	"the E.A.R.S. biolab takes the inputs of the biolab")
check(inputs ~= labs.biolab.inputs, "the variant gets its own list")
check(#labs["harene-infused-lab"].inputs == 1, "a variant with the same inputs stays")
check(labs["harene-infused-orphan"].inputs[1] == "x", "a lab that is not a variant of the other stays")
check(#logs == 1, "the change is logged")

-- Running twice changes nothing.
fix.data_final_fixes()
check(#logs == 1, "nothing more is logged")

-- Without labs nothing fails.
rawset(_G, "data", {raw = {}})
fix.data_final_fixes()

print("ok")
