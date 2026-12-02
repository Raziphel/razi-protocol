-- planet-rabbasca 0.24.4 copies every machine into an E.A.R.S. variant "harene-infused-<machine>" in its
-- data-final-fixes (data-final-fixes.lua:39, api.lua:173-200), with the crafting categories the machine has at that
-- moment. Mods loaded later and this mod still add categories to the originals, so the variants cannot make those
-- recipes: the E.A.R.S. electrochemical plant lacked seven categories, among them oil processing and K2 chemistry
-- (tests/load/check-mod found it, 2026-12-02). Each variant takes the categories of its machine it lacks; its own
-- stay.
local ears_crafting_categories = {}

local PREFIX = "harene-infused-"
local MACHINE_TYPES = { "assembling-machine", "furnace", "rocket-silo" }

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
				variant.crafting_categories = variant.crafting_categories or {}
				local has = {}
				for _, category in ipairs(variant.crafting_categories) do
					has[category] = true
				end
				local added = {}
				for _, category in ipairs(original.crafting_categories) do
					if not has[category] then
						has[category] = true
						variant.crafting_categories[#variant.crafting_categories + 1] = category
						added[#added + 1] = category
					end
				end
				if #added > 0 then
					log("razi-protocol: " .. name .. " takes the crafting categories " .. table.concat(added, ", ")
						.. " of " .. original.name)
				end
			end
		end
	end
end

return ears_crafting_categories
