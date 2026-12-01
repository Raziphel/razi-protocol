package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function has_prerequisite(technology, name)
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if prerequisite == name then return true end
	end
	return false
end

local function card_count(technology, name)
	local count = 0
	for _, ingredient in ipairs(technology.unit.ingredients or {}) do
		if (ingredient.name or ingredient[1]) == name then count = count + 1 end
	end
	return count
end

local function make_world(options)
	options = options or {}
	local technology = {
		["planet-discovery-castra"] = {prerequisites = {}},
		["kr-fusion-energy"] = {
			prerequisites = {"kr-energy-control-unit"},
			unit = {count = 800, time = 30, ingredients = {{"space-science-pack", 2}}},
		},
	}
	local tools = {['solaris-tech-card'] = {}}
	local logs = {}
	rawset(_G, "data", {raw = {technology = technology, tool = tools}})
	rawset(_G, "mods", options.no_technology and {} or {Krastorio2 = "2.0.0"})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	return {technology = technology, logs = logs}
end

local gate = require("prototypes.compatibility.Krastorio2-spaced-out.fusion_gate")
local world = make_world()
local fusion = world.technology["kr-fusion-energy"]
local original_unit = fusion.unit

gate.data_final_fixes()
check(has_prerequisite(fusion, "planet-discovery-castra"),
	"K2 fusion research follows Castra and the Solaris card")
check(card_count(fusion, "solaris-tech-card") == 1, "K2 fusion research costs the Solaris card")
check(card_count(fusion, "space-science-pack") == 1, "K2 fusion keeps its existing science")
check(original_unit.count == 800 and original_unit.time == 30,
	"K2 fusion's unit count and time remain unchanged")
gate.data_final_fixes()
check(card_count(fusion, "solaris-tech-card") == 1, "the Solaris card is not duplicated")
local prerequisite_count = 0
for _, prerequisite in ipairs(fusion.prerequisites) do
	if prerequisite == "planet-discovery-castra" then prerequisite_count = prerequisite_count + 1 end
end
check(prerequisite_count == 1, "the Castra prerequisite is not duplicated")

local absent = make_world({no_technology = true})
absent.technology["kr-fusion-energy"] = nil
gate.data_final_fixes()
check(absent.technology["planet-discovery-castra"] ~= nil,
	"a missing K2 fusion technology is skipped safely")

print("test_k2_fusion_gate: ok")
