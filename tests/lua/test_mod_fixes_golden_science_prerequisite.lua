---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The golden card of Secretas requires the steam recycler when nothing else is left before it.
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

local fix = require("prototypes.fixes.xy-k2so-enhancements-nulls-fork.golden_science_prerequisite")

local function run(technologies)
	logs = {}
	rawset(_G, "data", {raw = {technology = technologies}})
	fix.data_final_fixes()
	local golden = technologies["golden-science-pack"]
	return table.concat(golden and golden.prerequisites or {}, ",")
end

local function world(golden_prerequisites, recycler_prerequisites)
	return {
		["planet-discovery-secretas"] = {prerequisites = {"railgun"}},
		["steam-recycler"] = {prerequisites = recycler_prerequisites or {"planet-discovery-secretas"}},
		["golden-science-pack"] = {prerequisites = golden_prerequisites},
	}
end

check(run(world({})) == "steam-recycler", "an empty list gets the recycler")
check(#logs == 1, "the change is logged")
check(run(world(nil)) == "steam-recycler", "a missing list gets the recycler")
check(run(world({"planet-discovery-secretas"})) == "planet-discovery-secretas", "another prerequisite stays")
check(#logs == 0, "nothing is logged without a change")
check(run(world({}, {"golden-science-pack"})) == "", "no loop when the recycler requires the card")
check(run({["golden-science-pack"] = {prerequisites = {}}}) == "", "no recycler, no change")
check(run({}) == "", "no Secretas, no change")
