package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then error(message, 2) end
end

local function has_unlock(technology, recipe)
	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe then return true end
	end
	return false
end

local function has_prerequisite(technology, name)
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if prerequisite == name then return true end
	end
	return false
end

local function build()
	local technologies = {
		["kr-intergalactic-transceiver"] = {
			effects = {{type = "unlock-recipe", recipe = "kr-intergalactic-transceiver"}},
			prerequisites = {"kr-antimatter-reactor", "planet-discovery-crucible"}
		},
		["razi-stable-intergalactic-singularity"] = {effects = {}},
		["kr-logo"] = {prerequisites = {"kr-intergalactic-transceiver", "promethium-882-research"}},
		["kr-antimatter-reactor"] = {effects = {}},
		["planet-discovery-crucible"] = {effects = {}},
		["promethium-882-research"] = {effects = {}}
	}
	local logs = {}
	rawset(_G, "data", {raw = {technology = technologies}})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	package.loaded["prototypes.compatibility.Krastorio2-spaced-out.transceiver_endgame"] = nil
	package.loaded["prototypes.fixes.common.hidden_prerequisites"] = nil
	return technologies, logs,
		require("prototypes.compatibility.Krastorio2-spaced-out.transceiver_endgame"),
		require("prototypes.fixes.common.hidden_prerequisites")
end

local technologies, logs, fix, hidden_prerequisites = build()
fix.data_final_fixes()
local original = technologies["kr-intergalactic-transceiver"]
check(not has_unlock(original, "kr-intergalactic-transceiver"), "The K2 technology no longer unlocks the transceiver recipe")
check(has_unlock(technologies["razi-stable-intergalactic-singularity"], "kr-intergalactic-transceiver"),
	"The Razi endgame technology unlocks the transceiver recipe")
check(original.hidden == true, "The K2 technology that unlocks nothing is hidden")
check(logs[#logs] == "razi-protocol: kr-intergalactic-transceiver is hidden, it unlocks nothing",
	"Hiding the empty K2 technology is logged")
hidden_prerequisites.data_final_fixes()
local logo = technologies["kr-logo"]
check(not has_prerequisite(logo, "kr-intergalactic-transceiver"), "kr-logo no longer needs the hidden K2 technology")
for _, name in ipairs({"kr-antimatter-reactor", "planet-discovery-crucible", "promethium-882-research"}) do
	check(has_prerequisite(logo, name), "kr-logo keeps the visible route through " .. name)
end

local remaining_effects = {
	["kr-intergalactic-transceiver"] = {effects = {
		{type = "unlock-recipe", recipe = "kr-intergalactic-transceiver"},
		{type = "character-inventory-slots-bonus", modifier = 1}
	}},
	["razi-stable-intergalactic-singularity"] = {effects = {}}
}
rawset(_G, "data", {raw = {technology = remaining_effects}})
package.loaded["prototypes.compatibility.Krastorio2-spaced-out.transceiver_endgame"] = nil
require("prototypes.compatibility.Krastorio2-spaced-out.transceiver_endgame").data_final_fixes()
check(remaining_effects["kr-intergalactic-transceiver"].hidden ~= true,
	"A K2 technology with another effect remains visible")

print("test_transceiver_endgame: ok")
