---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The vaterite research follows Paracelsin, the only planet with vaterite.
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

local fix = require("prototypes.fixes.Crystalline-Library.vaterite_prerequisite")

local function run(technologies)
	logs = {}
	rawset(_G, "data", {raw = {technology = technologies}})
	fix.data_final_fixes()
	local vaterite = technologies["vaterite-processing"]
	return table.concat(vaterite and vaterite.prerequisites or {}, ",")
end

local function world(prerequisites, paracelsin_prerequisites)
	return {
		["planet-discovery-muria"] = {},
		["planet-discovery-paracelsin"] = {prerequisites = paracelsin_prerequisites},
		["vaterite-processing"] = {prerequisites = prerequisites},
	}
end

local fixed = world({"planet-discovery-muria"})
check(run(fixed) == "planet-discovery-paracelsin", "Paracelsin takes the place of Muria")
check(#logs == 1, "the change is logged")
check(run(fixed) == "planet-discovery-paracelsin" and #logs == 0, "a second run changes nothing")
check(run(world({"steam-power", "planet-discovery-muria"})) == "steam-power,planet-discovery-paracelsin",
	"another prerequisite stays")
check(run(world({"planet-discovery-paracelsin"})) == "planet-discovery-paracelsin" and #logs == 0,
	"the author's own fix is left alone")
check(run(world({"planet-discovery-muria"}, {"vaterite-processing"})) == "planet-discovery-muria",
	"no loop when Paracelsin requires vaterite")

local without_paracelsin = world({"planet-discovery-muria"})
without_paracelsin["planet-discovery-paracelsin"] = nil
check(run(without_paracelsin) == "planet-discovery-muria" and #logs == 0, "no Paracelsin, no change")
check(run({}) == "", "no Crystalline Library, no change")

print("test_mod_fixes_vaterite_prerequisite: ok")
