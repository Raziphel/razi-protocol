-- xy-k2so-enhancements-nulls-fork 0.8.6 takes planet-discovery-secretas out of the prerequisites of golden-science-pack
-- (patches/technology.lua:65) and puts nothing in its place unless Frozeta: Nuclear Winter is installed. The technology
-- is then open from the start of the game, although it needs gold plates of Secretas. The recipe of the gold plate comes
-- from steam-recycler, so golden-science-pack requires that technology when nothing else is left.
local golden_science_prerequisite = {}

local TECHNOLOGY, REQUIRED = "golden-science-pack", "steam-recycler"

function golden_science_prerequisite.data_final_fixes()
	local technologies = data.raw.technology or {}
	local golden, recycler = technologies[TECHNOLOGY], technologies[REQUIRED]
	if not golden or not recycler or next(golden.prerequisites or {}) then return end

	-- A recycler behind the golden card would close a loop.
	local seen, queue = {}, {REQUIRED}
	while #queue > 0 do
		local technology = technologies[table.remove(queue)]
		for _, name in ipairs(technology and technology.prerequisites or {}) do
			if name == TECHNOLOGY then return end
			if not seen[name] then
				seen[name] = true
				queue[#queue + 1] = name
			end
		end
	end

	golden.prerequisites = {REQUIRED}
	log("razi-protocol: " .. TECHNOLOGY .. " requires " .. REQUIRED)
end

return golden_science_prerequisite
