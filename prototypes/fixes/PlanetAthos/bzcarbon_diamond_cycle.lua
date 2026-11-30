local M = {}

-- Nexus's diamond-processing comes late (Nexus/prototypes/technology.lua: prerequisites atomacer and
-- ionit-liquefaction), and bzcarbon's data-updates makes low-density-structure, laser and advanced-electronics-2 wait
-- for it (bzcarbon/carbon-recipe-updates.lua:6-8). With bzcarbon but without the other BZ mods, bzcarbon's data-updates
-- runs before Athos's, and that loop overflows the recursive GetAllDescendants of PlanetAthos/data-updates.lua:28-35.
-- diamond-processing has no prerequisites from our data.lua until the start of our data-updates, which puts them back;
-- compatibility/bzcarbon/diamond_processing.lua then moves bzcarbon's technologies onto razi-bz-diamond-processing.
local name = "diamond-processing"
local saved_field = "razi_saved_prerequisites"

local function note(message)
	if log then
		log("razi-protocol: bz: " .. message)
	end
end

local function has(list, value)
	for _, entry in pairs(list or {}) do
		if entry == value then
			return true
		end
	end
	return false
end

function M.data()
	if not (mods and mods["bzcarbon"] and mods["PlanetAthos"]) then
		return
	end
	local technology = data.raw.technology and data.raw.technology[name]
	if not (technology and has(technology.prerequisites, "ionit-liquefaction")) then
		return
	end

	technology[saved_field] = technology.prerequisites
	technology.prerequisites = {}
	note(name .. " has no prerequisites until our data-updates, so bzcarbon makes no loop before Athos walks the tree")
end

function M.data_updates()
	local technology = data.raw.technology and data.raw.technology[name]
	local saved = technology and technology[saved_field]
	if not saved then
		return
	end

	local prerequisites = {}
	for _, prerequisite in ipairs(saved) do
		prerequisites[#prerequisites + 1] = prerequisite
	end
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if not has(prerequisites, prerequisite) then
			prerequisites[#prerequisites + 1] = prerequisite
		end
	end
	technology.prerequisites = prerequisites
	technology[saved_field] = nil
	note(name .. " has its prerequisites back: " .. table.concat(prerequisites, ", "))
end

return M
