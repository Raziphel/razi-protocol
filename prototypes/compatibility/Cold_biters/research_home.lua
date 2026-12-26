-- Everything the technologies of Cold biters give is made of the glands of its nests. cold_biters.lua moves the nests from
-- Nauvis to their homes (enemy_homes.lua), so the first technology requires the discovery of a home. Without homes (Easy)
-- there is no discovery to require and the technologies stay as they are.
local research_home = {}

local Graph = require("__razi_lib__/lib/technology_graph")
local enemy_autoplace = require("prototypes.compatibility.common.enemy_autoplace")

local NEST = "cb-cold-spawner"
local FIRST = "cb-cold-alien-tech"

-- Planets that name the nest and do not switch it off. Aquilo has the autoplace control only: its nests find no land.
local function nest_planets()
	local result = {}
	for name, planet in pairs(data.raw.planet or {}) do
		local entity = ((planet.map_gen_settings or {}).autoplace_settings or {}).entity or {}
		local entry = (entity.settings or {})[NEST]
		if entry and entry.frequency ~= 0 and entry.size ~= 0 then result[name] = true end
	end
	return result
end

-- The discovery of a home that comes first: one that no other candidate is required for.
local function first_discovery(technologies, planets)
	local candidates = {}
	for name, technology in pairs(technologies) do
		if not technology.hidden and technology.enabled ~= false then
			for _, effect in ipairs(technology.effects or {}) do
				if effect.type == "unlock-space-location" and planets[effect.space_location] then
					candidates[#candidates + 1] = name
					break
				end
			end
		end
	end
	table.sort(candidates)
	local first = candidates[1]
	for _, name in ipairs(candidates) do
		if Graph.reaches(technologies, first, name) then first = name end
	end
	return first
end

function research_home.data_final_fixes()
	local technologies = data.raw.technology or {}
	if not enemy_autoplace.enabled() or not technologies[FIRST] then return end

	local planets = nest_planets()
	if planets.nauvis then return end

	local discovery = first_discovery(technologies, planets)
	if discovery and Graph.add_prerequisite(technologies, FIRST, discovery) then
		log("razi-protocol: " .. FIRST .. " requires " .. discovery .. ", the cold nests are there")
	end
end

return research_home
