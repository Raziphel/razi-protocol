---@diagnostic disable: need-check-nil
-- Late journal milestones must wait for their card science, without pointing
-- back to research that follows the milestone in the technology tree.
package.path = "./?.lua;./?/init.lua;" .. package.path

local Graph = require("__razi_lib__/lib/technology_graph")
local data = require("scripts.journal.data")
local failures = {}

local function expect(ok, message)
	if not ok then failures[#failures + 1] = message end
end

local function has(list, wanted)
	for _, value in ipairs(list or {}) do
		if value == wanted then return true end
	end
	return false
end

local expected = {
	["outer-mastery"] = {"golden", "gas-manipulation", "matter-card"},
	["beetlejuice-gate"] = {"pathological", "refraction", "alien"},
	["umbra-gate"] = {"pathological", "refraction", "alien"},
	["vibrant-gate"] = {"metallurgic", "battlefield", "compression", "polishing", "bioengineering"},
	["vespera-gate"] = {"metallurgic", "battlefield", "compression", "polishing", "bioengineering"},
	["panglia"] = {"metallurgic", "battlefield", "compression", "polishing", "bioengineering"}
}

for quest_id, required_ids in pairs(expected) do
	local quest = data.by_id[quest_id]
	expect(quest ~= nil, "Missing journal quest " .. quest_id)
	for _, required_id in ipairs(required_ids) do
		expect(data.by_id[required_id] ~= nil,
			"Missing package quest " .. required_id .. " for " .. quest_id)
		expect(has(quest and quest.requires, required_id),
			quest_id .. " must require package quest " .. required_id)
	end
end

local matter = data.by_id["matter-card"]
expect(matter ~= nil, "Missing journal quest matter-card")
if matter then
	expect(#matter.requires == 1 and matter.requires[1] == "aquilo",
		"matter-card must be available after Aquilo, before Outer Frontier Mastery")
	expect(not has(matter.requires, "outer-mastery"),
		"matter-card must not be locked behind Outer Frontier Mastery")
end

-- Mock the source technology order around the late card gates. K2 unlocks
-- matter data after the cryogenic plant; the other edges mirror card prices.
local techs = {}
for _, quest in ipairs(data.quests) do
	if quest.tech then techs[quest.tech] = {prerequisites = {}} end
end

local function parents(technology, prerequisites)
	techs[technology] = techs[technology] or {prerequisites = {}}
	techs[technology].prerequisites = prerequisites
end

parents("kr-matter-tech-card", {"cryogenic-plant"})
parents("cryogenic-plant", {"planet-discovery-aquilo"})
parents("razi-outer-frontier-mastery", {
	"golden-science-pack", "s1_gas_manipulation_science_pack",
	"kr-matter-tech-card", "planet-discovery-vesta",
	"linox-technology_planet-discovery-linox"
})
parents("vibrant-discovery", {
	"metallurgic-science-pack", "battlefield-science-pack",
	"planetaris-compression-science", "planetaris-polishing-science-pack",
	"planetaris-bioengineering-science-pack", "planet-discovery-corrundum",
	"planet-discovery-apia-carnova"
})
parents("vespera-discovery", {
	"metallurgic-science-pack", "battlefield-science-pack",
	"planetaris-compression-science", "planetaris-polishing-science-pack",
	"planetaris-bioengineering-science-pack", "planet-discovery-corrundum",
	"planet-discovery-apia-carnova"
})
parents("panglia_planet_discovery_panglia", {
	"metallurgic-science-pack", "battlefield-science-pack",
	"planetaris-compression-science", "planetaris-polishing-science-pack",
	"planetaris-bioengineering-science-pack", "planet-discovery-apia-carnova",
	"planet-discovery-moshine"
})
parents("beetlejuice-discovery", {
	"planetaris-pathological-science-pack", "planetaris-refraction-science-pack",
	"ribbonia-tech-rocket-part", "planet-discovery-paracelsin",
	"planet-discovery-maraxsis"
})
parents("umbra-discovery", {
	"planetaris-pathological-science-pack", "planetaris-refraction-science-pack",
	"ribbonia-tech-rocket-part", "planet-discovery-paracelsin",
	"planet-discovery-maraxsis"
})

for _, quest in ipairs(data.quests) do
	if quest.tech then
		for _, required_id in ipairs(quest.requires or {}) do
			local prerequisite = data.by_id[required_id]
			if prerequisite and prerequisite.tech and prerequisite.tech ~= quest.tech then
				expect(not Graph.reaches(techs, prerequisite.tech, quest.tech),
					quest.id .. " requires descendant technology " .. prerequisite.tech)
			end
		end
	end
end

expect(Graph.reaches(techs, "razi-outer-frontier-mastery", "kr-matter-tech-card"),
	"Outer Frontier Mastery must follow the matter card technology")
expect(not Graph.reaches(techs, "kr-matter-tech-card", "razi-outer-frontier-mastery"),
	"The matter card technology must be available before Outer Frontier Mastery")
expect(Graph.find_cycle(techs) == nil, "Journal card prerequisites must stay acyclic")

if #failures > 0 then
	error("Journal requires regressions:\n- " .. table.concat(failures, "\n- "), 0)
end

print("Journal card prerequisites and technology order passed")
