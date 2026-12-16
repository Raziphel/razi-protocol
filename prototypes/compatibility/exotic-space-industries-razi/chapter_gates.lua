local M = {}
local Science = require("__razi_lib__/lib/science")
local Graph = require("__razi_lib__/lib/technology_graph")

-- The fork keeps its age packs in ei_data.science (exotic-space-industries-razi/lib/data.lua:51-160).
-- Its age milestones keep the ESI chain inside the mod (exotic-space-industries-razi/prototypes/age_techs.lua:13-124).
local age_packs = {
	{ name = "ei-dark-age-tech", rank = 1, gate = "ei-dark-age" },
	{ name = "ei-steam-age-tech", rank = 2, gate = "ei-steam-age" },
	{ name = "ei-electricity-age-tech", rank = 3, gate = "ei-electricity-age" },
	{ name = "ei-computer-age-tech", rank = 4, gate = "ei-computer-age" },
	{ name = "ei-advanced-computer-age-tech", rank = 5, gate = "ei-advanced-computer-age-tech" },
	{ name = "ei-alien-computer-age-tech", rank = 5, gate = "ei-alien-computer-age-tech" },
	{ name = "ei-quantum-age-tech", rank = 6, gate = "ei-quantum-age" },
	{ name = "ei-fusion-quantum-age-tech", rank = 6, gate = "ei-quantum-age" },
	{ name = "ei-imersite-quantum-age-tech", rank = 6, gate = "ei-quantum-age" },
	{ name = "ei-matter-quantum-age-tech", rank = 6, gate = "ei-quantum-age" },
	{ name = "ei-exotic-age-tech", rank = 7, gate = "ei-exotic-age" },
	{ name = "ei-black-hole-exotic-age-tech", rank = 7, gate = "ei-exotic-age" },
}

local package_by_name = {}
local age_gates = {}
for _, pack in ipairs(age_packs) do
	package_by_name[pack.name] = pack
	age_gates[pack.gate] = true
end

local chapter_cards = {
	[4] = "solaris-tech-card",
	[5] = "vibrant-tech-card",
	[6] = "beetlejuice-tech-card",
	[7] = "deep-space-tech-card",
}

local chapter_prerequisites = {
	{ technology = "ei-dark-age", prerequisite = "electronics" },
	{ technology = "ei-dark-age", prerequisite = "planet-discovery-nauvis", optional = true },
	{ technology = "ei-computer-age", prerequisite = "planet-discovery-castra" },
	{ technology = "ei-advanced-computer-age-tech", prerequisite = "planet-discovery-ribbonia" },
	{ technology = "ei-alien-computer-age-tech", prerequisite = "planet-discovery-ribbonia" },
	{ technology = "ei-gaia", prerequisite = "planet-discovery-ribbonia" },
	{ technology = "ei-gaia", prerequisite = "planet-discovery-fulgora" },
	{ technology = "ei-quantum-age", prerequisite = "planet-discovery-cubium" },
	{ technology = "ei-exotic-age", prerequisite = "razi-singularity-theory" },
}

-- Read by the overhauls FUnit suite.
M.chapter_prerequisites = chapter_prerequisites

for _, gate in ipairs(chapter_prerequisites) do
	age_gates[gate.technology] = true
end
age_gates["ei-gaia"] = true

local card_order = {
	"solaris-tech-card", "vibrant-tech-card", "beetlejuice-tech-card", "deep-space-tech-card",
}

local function note(message)
	if log then
		log("razi-protocol: esi: " .. message)
	end
end

local function highest_age_pack(ingredients)
	local highest
	for _, ingredient in ipairs(ingredients or {}) do
		local pack = package_by_name[ingredient.name or ingredient[1]]
		if pack and (not highest or pack.rank > highest.rank) then
			highest = pack
		end
	end
	return highest
end

local function has_ingredient(ingredients, name)
	for _, ingredient in ipairs(ingredients or {}) do
		if (ingredient.name or ingredient[1]) == name then
			return true
		end
	end
	return false
end

local function has_ei_prerequisite(technology)
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if prerequisite:sub(1, 3) == "ei-" then
			return true
		end
	end
	return false
end

local function technology_names(technologies)
	local names = {}
	for name, technology in pairs(technologies) do
		if name:sub(1, 3) == "ei-" and technology.unit and not technology.hidden and technology.enabled ~= false then
			names[#names + 1] = name
		end
	end
	table.sort(names)
	return names
end

local function add_chapter_prerequisites(technologies, names)
	local eligible = {}
	for _, name in ipairs(names) do
		eligible[name] = true
	end
	for _, gate in ipairs(chapter_prerequisites) do
		if eligible[gate.technology] then
			if not technologies[gate.prerequisite] then
				if not gate.optional then
					note(gate.technology .. " has no " .. gate.prerequisite .. " technology; chapter gate skipped")
				end
			else
				Graph.add_prerequisite(technologies, gate.technology, gate.prerequisite)
			end
		end
	end
end

local function add_rocket_control_speed_module(technologies)
	local technology = technologies["ei-rocket-control-unit"]
	if not technology then
		return
	end
	local prerequisites = technology.prerequisites or {}
	for _, prerequisite in ipairs(prerequisites) do
		if prerequisite == "speed-module" then
			return
		end
	end
	if not technologies["speed-module"] then
		note("ei-rocket-control-unit has no speed-module technology; prerequisite skipped")
		return
	end
	-- ESI defines this technology with only ei-computer-age
	-- (exotic-space-industries-razi/prototypes/computer_age/computer_prototypes.lua:2427).
	if #prerequisites ~= 1 or prerequisites[1] ~= "ei-computer-age" then
		note("ei-rocket-control-unit prerequisites changed; speed-module prerequisite skipped")
		return
	end
	if Graph.add_prerequisite(technologies, "ei-rocket-control-unit", "speed-module") then
		note("ei-rocket-control-unit now requires speed-module")
	end
end

local function add_chapter_cards(technologies, names)
	local counts = {}
	local missing = {}
	for _, card in ipairs(card_order) do
		counts[card] = 0
	end

	for _, name in ipairs(names) do
		local technology = technologies[name]
		local pack = highest_age_pack(technology.unit.ingredients)
		local card = name == "ei-gaia" and "vibrant-tech-card" or (pack and chapter_cards[pack.rank])
		if card then
			if Science.exists(card) then
				technology.unit.ingredients = technology.unit.ingredients or {}
				Science.add_pack(technology.unit.ingredients, card, 1)
				if has_ingredient(technology.unit.ingredients, card) then
					counts[card] = counts[card] + 1
				end
			else
				missing[card] = true
			end
		end
	end

	for _, card in ipairs(card_order) do
		if missing[card] then
			note("chapter card " .. card .. " is missing; affected technology costs keep their existing ingredients")
		end
	end
	return counts
end

local function add_root_gates(technologies, names)
	local roots = {}
	for _, name in ipairs(names) do
		local technology = technologies[name]
		if not age_gates[name] and not has_ei_prerequisite(technology) then
			local pack = highest_age_pack(technology.unit.ingredients)
			local gate = pack and pack.gate
			if gate then
				if not technologies[gate] then
					note(name .. " has no " .. gate .. " technology; age gate skipped")
				elseif Graph.add_prerequisite(technologies, name, gate) then
					roots[#roots + 1] = name .. " -> " .. gate
				end
			end
		end
	end
	return roots
end

function M.data_final_fixes()
	if not (mods and mods["exotic-space-industries-razi"]) then
		return
	end

	local technologies = data.raw.technology or {}
	local names = technology_names(technologies)
	add_chapter_prerequisites(technologies, names)
	add_rocket_control_speed_module(technologies)
	local counts = add_chapter_cards(technologies, names)
	local roots = add_root_gates(technologies, names)
	local card_counts = {}
	for _, card in ipairs(card_order) do
		card_counts[#card_counts + 1] = card .. "=" .. counts[card]
	end
	note("chapter cards: " .. table.concat(card_counts, ", ") .. "; root gates: "
		.. (#roots > 0 and table.concat(roots, ", ") or "none"))
end

return M
