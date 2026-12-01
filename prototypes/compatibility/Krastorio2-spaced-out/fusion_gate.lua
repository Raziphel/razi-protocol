-- K2 allows fusion energy (kr-fusion-energy) to be researched before Solaris;
-- this compatibility makes it wait for that chapter by requiring
-- planet-discovery-castra, which unlocks the Solaris card, and adding that card
-- to the research cost.
-- Sources: Krastorio2_2.1.4/prototypes/technologies/utility-science-pack.lua:114
-- (technology definition); Krastorio2-spaced-out_2.0.19/prototypes/technologies/space-age.lua:437
-- (fusion is a prerequisite of antimatter reactor); prototypes/industry/cards/lab_cards.lua:32-37
-- (Solaris card unlocked by planet-discovery-castra).

local M = {}
local Graph = require("__razi_lib__/lib/technology_graph")
local Science = require("__razi_lib__/lib/science")

local technology_name = "kr-fusion-energy"
local chapter_gate = "planet-discovery-castra"
local chapter_card = "solaris-tech-card"

local function note(message)
	if log then
		log("razi-protocol: Krastorio2-spaced-out: " .. message)
	end
end

function M.data_final_fixes()
	local technologies = data.raw.technology or {}
	local technology = technologies[technology_name]
	if not technology then
		return
	end
	if not technologies[chapter_gate] then
		note(technology_name .. " has no " .. chapter_gate .. " technology; fusion gate skipped")
		return
	end
	if not (technology.unit and technology.unit.ingredients) then
		note(technology_name .. " has no research unit; fusion card skipped")
		return
	end
	if not Science.exists(chapter_card) then
		note(chapter_card .. " is missing; fusion card skipped")
		return
	end
	if Graph.reaches(technologies, chapter_gate, technology_name) then
		note(technology_name .. " already gates " .. chapter_gate .. "; fusion change skipped to avoid a cycle")
		return
	end

	if Science.add_pack(technology.unit.ingredients, chapter_card, 1) then
		note(technology_name .. " now costs " .. chapter_card)
	end
	if Graph.add_prerequisite(technologies, technology_name, chapter_gate) then
		note(technology_name .. " now requires " .. chapter_gate)
	end
end

return M
