-- Foliax researches on its own packs, so its whole tree sits in chapter 1, next to Gleba. Some of its
-- technologies give force-wide bonuses or buildings that the rest of the pack gives chapters later: infinite
-- worker robot speed and cargo size (foliax_3.0.13/prototypes/technology.lua:1535-1557), Krastorio 2 weapons
-- and turrets, the third quality module, infinite military upgrades (technology.lua:2617-2712), promethium
-- chunks from Foliax asteroids (foliax-promethium-one..five) and infinite research productivity
-- (technology.lua:2178). Add the discovery gates of their chapter, the way chapter_gates.lua does for the
-- Krastorio 2 buildings. Ancestors of foliax-exodus stay untouched, so the Foliax rocket does not move.
-- Foliax makes promethium chunks through its research, while bm-promethium-ore also occurs on Balack and Fulgora.
-- Only Foliax provides research data for the Promethium card before the system edge.

local M = {}
local Graph = require("__razi_lib__/lib/technology_graph")

M.chapters = {
	["foliax-worker-robots-speed"] = 2,
	["foliax-military-weapons-five"] = 2,
	["foliax-military-weapons-six"] = 2,
	["foliax-military-weapons-seven"] = 2,
	["foliax-military-turret-six"] = 2,
	["foliax-military-turret-nine"] = 2,
	["foliax-quality-module-three"] = 2,
	["foliax-worker-robots-storage"] = 3,
	["foliax-military-upgrades-one"] = 3,
	["foliax-military-upgrades-two"] = 3,
	["foliax-promethium-one"] = 3,
	["foliax-research-productivity"] = 4,
}

M.gates = {
	[2] = {"planet-discovery-ribbonia", "planet-discovery-muria"},
	[3] = {"planet-discovery-cubium", "planet-discovery-tenebris"},
	[4] = {"razi-outer-frontier-mastery"},
}

local function note(message)
	if log then
		log("razi-protocol: foliax: " .. message)
	end
end

function M.data_final_fixes()
	if not (mods and mods["foliax"]) then
		return
	end

	local technologies = data.raw.technology or {}
	local names = {}
	for name in pairs(M.chapters) do
		names[#names + 1] = name
	end
	table.sort(names)

	for _, name in ipairs(names) do
		if not technologies[name] then
			note(name .. " skipped: no such technology")
		elseif Graph.reaches(technologies, "foliax-exodus", name) then
			note(name .. " skipped: it is an ancestor of foliax-exodus")
		else
			for _, gate in ipairs(M.gates[M.chapters[name]]) do
				if not technologies[gate] then
					note(name .. " skipped missing chapter gate " .. gate)
				elseif Graph.add_prerequisite(technologies, name, gate) then
					note(name .. " gained chapter gate " .. gate)
				end
			end
		end
	end
end

return M
