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

local function tech(prerequisites)
	return {prerequisites = prerequisites or {}, unit = {count = 100, time = 30, ingredients = {{"foliax-research-violence", 1}}}}
end

local technologies = {
	["planet-discovery-ribbonia"] = tech(),
	["planet-discovery-muria"] = tech(),
	["planet-discovery-cubium"] = tech(),
	["planet-discovery-tenebris"] = tech(),
	["razi-outer-frontier-mastery"] = tech(),
	["foliax-logistic-network"] = tech(),
	["foliax-exodus"] = tech({"foliax-logistic-network"}),
	["foliax-worker-robots-speed"] = tech({"foliax-logistic-network"}),
	["foliax-worker-robots-storage"] = tech({"foliax-logistic-network"}),
	["foliax-military-weapons-five"] = tech(),
	["foliax-military-turret-six"] = tech({"foliax-military-weapons-five"}),
	["foliax-promethium-one"] = tech(),
	["foliax-research-productivity"] = tech({"foliax-promethium-one"}),
	-- an ancestor of the Foliax rocket must keep its prerequisites
	["foliax-quality-module-three"] = tech(),
}
technologies["foliax-exodus"].prerequisites[2] = "foliax-quality-module-three"

local logs = {}
rawset(_G, "data", {raw = {technology = technologies}})
rawset(_G, "mods", {foliax = "3.0.13"})
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local gates = require("prototypes.compatibility.foliax.research_gates")
gates.data_final_fixes()

check(has_prerequisite(technologies["foliax-worker-robots-speed"], "planet-discovery-ribbonia")
	and has_prerequisite(technologies["foliax-worker-robots-speed"], "planet-discovery-muria"),
	"robot speed follows chapter 2")
check(has_prerequisite(technologies["foliax-worker-robots-storage"], "planet-discovery-cubium")
	and has_prerequisite(technologies["foliax-worker-robots-storage"], "planet-discovery-tenebris"),
	"robot cargo size follows chapter 3")
check(not has_prerequisite(technologies["foliax-worker-robots-storage"], "planet-discovery-ribbonia"),
	"a technology gets only the gates of its own chapter")
check(has_prerequisite(technologies["foliax-military-turret-six"], "planet-discovery-ribbonia"),
	"the rocket turret gets its own gate, for saves where its prerequisite is already researched")
check(has_prerequisite(technologies["foliax-promethium-one"], "planet-discovery-cubium"),
	"Foliax promethium follows chapter 3")
check(has_prerequisite(technologies["foliax-research-productivity"], "razi-outer-frontier-mastery"),
	"research productivity follows chapter 4")
check(#technologies["foliax-quality-module-three"].prerequisites == 0,
	"an ancestor of the Foliax rocket is not gated")
check(technologies["foliax-worker-robots-speed"].unit.ingredients[1][1] == "foliax-research-violence"
	and #technologies["foliax-worker-robots-speed"].unit.ingredients == 1,
	"research costs stay on Foliax packs")

local skipped = false
for _, message in ipairs(logs) do
	skipped = skipped or message:find("foliax-quality-module-three skipped", 1, true) ~= nil
end
check(skipped, "the skipped rocket ancestor is logged")

local count = #technologies["foliax-worker-robots-speed"].prerequisites
gates.data_final_fixes()
check(#technologies["foliax-worker-robots-speed"].prerequisites == count, "a second run adds nothing")

rawset(_G, "mods", {})
technologies["foliax-military-weapons-six"] = tech()
gates.data_final_fixes()
check(#technologies["foliax-military-weapons-six"].prerequisites == 0, "without Foliax nothing changes")

print("test_foliax_research_gates: ok")
