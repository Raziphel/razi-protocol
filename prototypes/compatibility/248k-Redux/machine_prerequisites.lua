-- 248k-Redux_2.1.53/prototypes/248k_techs.lua:279-297,386-408 unlocks recipes
-- el_ceramic and el_kerosene_basic, while the prerequisite lists at
-- 248k-Redux_2.1.53/prototypes/248k_techs.lua:283,390
-- omit automation-2 and oil-processing. In 248k-Redux_2.1.53/prototypes/el_recipes.lua:1411-1427,
-- el_ceramic uses crafting-with-fluid; Factorio 2.1.25 data/base/prototypes/entity/entities.lua:3257-3339
-- shows assembling-machine-2 supports that category, and base/prototypes/technology.lua:1939-1950
-- unlocks it with automation-2. 248k-Redux_2.1.53/prototypes/el_recipes.lua:1511-1527 puts el_kerosene_basic
-- in oil-processing; Factorio 2.1.25 data/base/prototypes/entity/entities.lua:8393-8417 shows
-- oil-refinery supports that category, and base/prototypes/technology.lua:4603-4625 unlocks it
-- with oil-processing. Add these missing prerequisites so the recipes do not precede their machines.
local machine_prerequisites = {}

local required = {
	{technology = "el_ALK_tech", prerequisite = "automation-2"},
	{technology = "el_kerosene_tech", prerequisite = "oil-processing"},
}

local function requires(technologies, start, wanted)
	local seen = {}
	local queue = {start}
	local cursor = 1
	while cursor <= #queue do
		local technology = technologies[queue[cursor]]
		cursor = cursor + 1
		for _, prerequisite in ipairs(technology and technology.prerequisites or {}) do
			if prerequisite == wanted then
				return true
			end
			if not seen[prerequisite] then
				seen[prerequisite] = true
				queue[#queue + 1] = prerequisite
			end
		end
	end
	return false
end

function machine_prerequisites.data_final_fixes()
	if not (mods and mods["248k-Redux"]) then
		return
	end

	local technologies = data and data.raw and data.raw.technology or {}
	for _, entry in ipairs(required) do
		local technology = technologies[entry.technology]
		if technology and technologies[entry.prerequisite] and not requires(technologies, entry.technology, entry.prerequisite)
			and not requires(technologies, entry.prerequisite, entry.technology) then
			technology.prerequisites = technology.prerequisites or {}
			table.insert(technology.prerequisites, entry.prerequisite)
			log("razi-protocol: 248k: " .. entry.technology .. " requires " .. entry.prerequisite
				.. ": its recipe needs that machine")
		end
	end
end

return machine_prerequisites
