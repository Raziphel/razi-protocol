-- Crystalline-Library_1.0.2/prototypes/technology.lua:6-7 puts vaterite-processing after Muria when both Muria and
-- Paracelsin are installed. The technology asks for vaterite, which only the rocks of Paracelsin give
-- (Paracelsin_1.13.6/prototypes/planet.lua:262-267), so on Muria the task cannot be done and on Paracelsin the technology
-- waits for the other planet. It requires Paracelsin, as it does without Muria (technology.lua:4-5).
local vaterite_prerequisite = {}

local Graph = require("__razi_lib__/lib/technology_graph")

local TECHNOLOGY = "vaterite-processing"
local WRONG, RIGHT = "planet-discovery-muria", "planet-discovery-paracelsin"

function vaterite_prerequisite.data_final_fixes()
	local technologies = data.raw.technology or {}
	local technology = technologies[TECHNOLOGY]
	if not technology or not technologies[RIGHT] or Graph.reaches(technologies, RIGHT, TECHNOLOGY) then return end

	local kept, found = {}, false
	for _, name in ipairs(technology.prerequisites or {}) do
		if name == WRONG then found = true else kept[#kept + 1] = name end
	end
	if not found then return end

	technology.prerequisites = kept
	Graph.add_prerequisite(technologies, TECHNOLOGY, RIGHT)
	log("razi-protocol: " .. TECHNOLOGY .. " requires " .. RIGHT .. " instead of " .. WRONG)
end

return vaterite_prerequisite
