local M = {}

local gate_name = "promethium-882-research"
local card_name = "deep-space-tech-card"

local function technologies()
	return data.raw.technology or {}
end

local function ancestor(start, wanted, seen)
	if start == wanted then
		return true
	end

	local technology = technologies()[start]
	if not technology then
		return false
	end

	seen = seen or {}
	if seen[start] then
		return false
	end
	seen[start] = true

	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if ancestor(prerequisite, wanted, seen) then
			return true
		end
	end

	return false
end

local function uses_deep_space_card(technology)
	for _, ingredient in ipairs(technology.unit and technology.unit.ingredients or {}) do
		if (ingredient.name or ingredient[1]) == card_name then
			return true
		end
	end

	return false
end

local function note(technology_name)
	if log then
		log("razi-protocol: deep-space: " .. technology_name .. " requires " .. gate_name .. " for " .. card_name)
	end
end

-- Deep-space cards are rank 5 and only Omega lab accepts them (prototypes/industry/cards/system_card_laboratories.lua:17,26).
function M.data_final_fixes()
	local techs = technologies()
	if not techs[gate_name] then
		return
	end

	local names = {}
	for name, technology in pairs(techs) do
		if technology.hidden ~= true and uses_deep_space_card(technology) then
			names[#names + 1] = name
		end
	end
	table.sort(names)

	for _, name in ipairs(names) do
		if not ancestor(name, gate_name) and not ancestor(gate_name, name) then
			local technology = techs[name]
			technology.prerequisites = technology.prerequisites or {}
			technology.prerequisites[#technology.prerequisites + 1] = gate_name
			note(name)
		end
	end
end

return M
