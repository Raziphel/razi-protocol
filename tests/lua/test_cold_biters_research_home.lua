---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The research of Cold biters waits for a planet with its nests.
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
rawset(_G, "mods", {})

local research_home = require("prototypes.compatibility.Cold_biters.research_home")

local FIRST = "cb-cold-alien-tech"

local function planet(entry, control)
	return {map_gen_settings = {
		autoplace_controls = control and {frost_enemy_base = {}} or {},
		autoplace_settings = {entity = {settings = {["cb-cold-spawner"] = entry}}},
	}}
end

local function discovery(location, prerequisites)
	return {effects = {{type = "unlock-space-location", space_location = location}}, prerequisites = prerequisites}
end

local function run(planets, routing)
	logs = {}
	local technologies = {
		["chemical-science-pack"] = {},
		[FIRST] = {prerequisites = {"chemical-science-pack"}},
		-- One technology opens Secretas and its moon Frozeta.
		["planet-discovery-secretas"] = {
			effects = {{type = "unlock-space-location", space_location = "secretas"},
				{type = "unlock-space-location", space_location = "frozeta"}},
			prerequisites = {"planet-discovery-paracelsin"},
		},
		["planet-discovery-paracelsin"] = discovery("paracelsin"),
		["planet-discovery-aquilo"] = discovery("aquilo"),
		["planet-discovery-nexus"] = discovery("nexus", {"planet-discovery-secretas"}),
	}
	rawset(_G, "settings", {startup = {["razi-enable-enemy-routing"] = {value = routing ~= false}}})
	rawset(_G, "data", {raw = {technology = technologies, planet = planets}})
	research_home.data_final_fixes()
	return table.concat(technologies[FIRST].prerequisites, ",")
end

local off = {frequency = 0, size = 0, richness = 0}

check(run({frozeta = planet({}), aquilo = planet(nil, true), nexus = planet(off)})
	== "chemical-science-pack,planet-discovery-secretas", "the research waits for the discovery of Frozeta")
check(#logs == 1, "the change is logged")
check(run({frozeta = planet({}), paracelsin = planet({})}) == "chemical-science-pack,planet-discovery-paracelsin",
	"with two homes the first of them is enough")
check(run({nexus = planet({}), frozeta = planet({})}) == "chemical-science-pack,planet-discovery-secretas",
	"the earlier home wins over the alphabet")
check(run({aquilo = planet(off), nexus = planet(off), nauvis = {}}) == "chemical-science-pack" and #logs == 0,
	"without a home nothing changes")
check(run({nauvis = planet({}), frozeta = planet({})}) == "chemical-science-pack", "nests on Nauvis need no travel")
check(run({frozeta = planet({})}, false) == "chemical-science-pack", "with enemy routing off nothing changes")

rawset(_G, "data", {raw = {technology = {}, planet = {}}})
logs = {}
research_home.data_final_fixes()
check(#logs == 0, "no Cold biters, no change")

print("test_cold_biters_research_home: ok")
