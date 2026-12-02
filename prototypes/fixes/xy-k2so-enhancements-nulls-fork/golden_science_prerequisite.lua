-- xy-k2so-enhancements-nulls-fork 0.8.6 removes Secretas from Golden Science without Frozeta Nuclear Winter
-- (patches/technology.lua:51-67). Keep the chapter gate without replacing other mods' prerequisites.
local golden_science_prerequisite = {}

local GOLDEN = "golden-science-pack"
local SECRETAS = "planet-discovery-secretas"

local function depends_on(technologies, start, target)
	local seen, queue = {}, {start}
	while #queue > 0 do
		local name = table.remove(queue)
		if name == target then
			return true
		end
		if not seen[name] then
			seen[name] = true
			local technology = technologies[name]
			for _, prerequisite in ipairs(technology and technology.prerequisites or {}) do
				queue[#queue + 1] = prerequisite
			end
		end
	end
	return false
end

function golden_science_prerequisite.data_final_fixes()
	if not (mods and mods["xy-k2so-enhancements-nulls-fork"] and not mods["frozeta-nuclear-winter"]) then
		return
	end

	local technologies = data.raw.technology or {}
	local golden = technologies[GOLDEN]
	if not golden or not technologies[SECRETAS] or depends_on(technologies, GOLDEN, SECRETAS) then
		return
	end
	if depends_on(technologies, SECRETAS, GOLDEN) then
		log("razi-protocol: " .. GOLDEN .. " not made to require " .. SECRETAS .. ": that would create a prerequisite cycle")
		return
	end

	golden.prerequisites = golden.prerequisites or {}
	table.insert(golden.prerequisites, SECRETAS)
	log("razi-protocol: " .. GOLDEN .. " requires " .. SECRETAS .. " to stay in the Beetlejuice chapter")
end

return golden_science_prerequisite
