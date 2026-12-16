-- planet-rabbasca copies every machine into an E.A.R.S. variant "harene-infused-<machine>" (api.lua:173-200) with the
-- crafting categories the machine has at that moment. Up to 0.24.4 it did so in its data-final-fixes, since 0.24.5 in
-- its data-updates (scripts/create-ears-variants.lua). Mods change the categories of the originals after the copy:
-- - mods loaded later and this mod add categories, so the variants could not make those recipes (the E.A.R.S.
--   electrochemical plant lacked seven, among them oil processing and K2 chemistry; tests/load/check-mod, 2026-12-02);
-- - planet-ferrum leaves the fabricator one category (data-final-fixes.lua:94) after Castra and Voidcraft gave every
--   assembler theirs, and maraxsis takes fluid filtration from the K2 advanced chemical plant
--   (compat/krastorio-2-final-fixes.lua:25), so the variants could make what their machines cannot.
-- Rabbasca gives a variant no categories of its own: each variant takes the categories of its machine.
local ears_crafting_categories = {}

local PREFIX = "harene-infused-"
local MACHINE_TYPES = { "assembling-machine", "furnace", "rocket-silo" }

---@param categories string[]|nil
---@return table<string, boolean>
local function set_of(categories)
	local result = {}
	for _, category in ipairs(categories or {}) do
		result[category] = true
	end
	return result
end

function ears_crafting_categories.data_final_fixes()
	for _, type_name in ipairs(MACHINE_TYPES) do
		local machines = data.raw[type_name] or {}
		local names = {}
		for name in pairs(machines) do
			if name:sub(1, #PREFIX) == PREFIX then
				names[#names + 1] = name
			end
		end
		table.sort(names)
		for _, name in ipairs(names) do
			local variant = machines[name]
			local original = machines[name:sub(#PREFIX + 1)]
			if original and variant.factoriopedia_alternative == original.name and original.crafting_categories then
				local has, wanted = set_of(variant.crafting_categories), set_of(original.crafting_categories)
				local added, removed = {}, {}
				for _, category in ipairs(original.crafting_categories) do
					if not has[category] then
						has[category] = true
						added[#added + 1] = category
					end
				end
				for _, category in ipairs(variant.crafting_categories or {}) do
					if not wanted[category] then
						wanted[category] = true
						removed[#removed + 1] = category
					end
				end
				if #added > 0 or #removed > 0 then
					local categories = {}
					for index, category in ipairs(original.crafting_categories) do
						categories[index] = category
					end
					variant.crafting_categories = categories
					if #added > 0 then
						log("razi-protocol: " .. name .. " takes the crafting categories " .. table.concat(added, ", ")
							.. " of " .. original.name)
					end
					if #removed > 0 then
						log("razi-protocol: " .. name .. " loses the crafting categories " .. table.concat(removed, ", ")
							.. " that " .. original.name .. " does not have")
					end
				end
			end
		end
	end
end

return ears_crafting_categories
