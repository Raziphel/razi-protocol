local M = {}
local Science = require("__razi_lib__/lib/science")
local system_laboratories = require("prototypes.industry.cards.system_card_laboratories")

-- ESI's late lab pass gives the big lab the vanilla lab inputs and every ESI age pack
-- (exotic-space-industries-razi/scripts/data-final-updates/labs.lua:11-34).
local age_packs = {
	{ name = "ei-dark-age-tech", rank = 1 },
	{ name = "ei-steam-age-tech", rank = 2 },
	{ name = "ei-electricity-age-tech", rank = 3 },
	{ name = "ei-computer-age-tech", rank = 4 },
	{ name = "ei-advanced-computer-age-tech", rank = 5 },
	{ name = "ei-alien-computer-age-tech", rank = 5 },
	{ name = "ei-quantum-age-tech", rank = 6 },
	{ name = "ei-fusion-quantum-age-tech", rank = 6 },
	{ name = "ei-imersite-quantum-age-tech", rank = 6 },
	{ name = "ei-matter-quantum-age-tech", rank = 6 },
	{ name = "ei-exotic-age-tech", rank = 7 },
	{ name = "ei-black-hole-exotic-age-tech", rank = 7 },
}

local pack_by_name = {}
local pack_tier = {}
for _, pack in ipairs(age_packs) do
	pack_by_name[pack.name] = true
	pack_tier[pack.name] = pack.rank <= 3 and 1 or (pack.rank == 4 and 2 or pack.rank - 2)
end

local function note(message)
	if log then
		log("razi-protocol: esi: " .. message)
	end
end

local function lab_names()
	local names = {}
	for name in pairs(system_laboratories.native) do
		if name ~= "ei-big-lab" then
			names[#names + 1] = name
		end
	end
	table.sort(names)
	return names
end

local function has_age_pack(tools, items, name)
	return tools[name] ~= nil or items[name] ~= nil
end

local function add_age_packs_to_native_labs(labs, tools, items)
	for _, name in ipairs(lab_names()) do
		local lab = labs[name]
		local tier = system_laboratories.native[name]
		if name == "kr-advanced-lab" and not labs["thermodynamics-lab"] then
			-- system_card_laboratories raises this fallback lab later in the same data-final-fixes pass.
			tier = 3
		end
		if lab and lab.inputs and tier then
			local added = 0
			for _, pack in ipairs(age_packs) do
				if pack_tier[pack.name] <= tier and has_age_pack(tools, items, pack.name)
					and Science.add_lab_input(lab, pack.name, false) then
					added = added + 1
				end
			end
			if added > 0 then
				note(name .. " accepts " .. added .. " additional ESI age packs")
			end
		end
	end
end

local function same_inputs(first, second)
	if #first ~= #second then
		return false
	end
	for index, input in ipairs(first) do
		if second[index] ~= input then
			return false
		end
	end
	return true
end

local function set_big_lab_inputs(labs, tools, items)
	local big_lab = labs["ei-big-lab"]
	if not (big_lab and big_lab.inputs) then
		return
	end

	local source = labs.biolab or labs.lab
	local inputs, seen = {}, {}
	for _, input in ipairs(source and source.inputs or {}) do
		if not pack_by_name[input] and not seen[input] then
			inputs[#inputs + 1] = input
			seen[input] = true
		end
	end
	for _, pack in ipairs(age_packs) do
		if pack.rank <= 4 and has_age_pack(tools, items, pack.name) and not seen[pack.name] then
			inputs[#inputs + 1] = pack.name
			seen[pack.name] = true
		end
	end

	local old_count = #big_lab.inputs
	if not same_inputs(big_lab.inputs, inputs) then
		big_lab.inputs = inputs
		note("ei-big-lab inputs " .. old_count .. " -> " .. #inputs)
	end
end

function M.data_final_fixes()
	if not (mods and mods["exotic-space-industries-razi"]) then
		return
	end

	local labs = data.raw.lab or {}
	local tools = data.raw.tool or {}
	local items = data.raw.item or {}
	add_age_packs_to_native_labs(labs, tools, items)
	set_big_lab_inputs(labs, tools, items)
end

return M
