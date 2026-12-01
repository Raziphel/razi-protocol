local muluna_data_category = {}

-- Krastorio 2 Spaced Out 2.0.19 gives kr-advanced-assembling-machine the crafting category
-- "crafting-with-fluid-and-data" in its data stage (prototypes/compatibility/planets/muluna.lua:69-72),
-- but planet-muluna 2.9.16 creates that recipe-category only in its data-final-fixes
-- (prototypes/final-fixes/data-cells.lua:93-101). Rigor Module 2.0.0 reads the categories of every
-- machine in its own data-final-fixes, which runs before Muluna's, and fails on the category it cannot
-- find (data-final-fixes.lua:594). The category is declared here, in data-updates, with Muluna's
-- values, only while some machine lists it and no prototype exists; Muluna's extend later replaces it
-- with the same prototype.
-- Remove this module when Rigor Module skips unknown categories or Muluna creates the category earlier.

local CATEGORY = "crafting-with-fluid-and-data"
local MACHINE_TYPES = {"assembling-machine", "furnace", "rocket-silo"}

local function listed_by(raw)
	for _, machine_type in ipairs(MACHINE_TYPES) do
		for name, machine in pairs(raw[machine_type] or {}) do
			for _, category in pairs(machine.crafting_categories or {}) do
				if category == CATEGORY then
					return machine_type .. "/" .. name
				end
			end
		end
	end
	return nil
end

function muluna_data_category.data_updates()
	local raw = data and data.raw
	if not raw or (raw["recipe-category"] or {})[CATEGORY] then
		return
	end
	local machine = listed_by(raw)
	if not machine then
		return
	end
	data:extend({
		{
			type = "recipe-category",
			name = CATEGORY,
			order = "a[fluid]-b[data]",
		},
	})
	log("razi-protocol: recipe-category " .. CATEGORY .. " declared in data-updates: " .. machine
		.. " lists it before planet-muluna creates it in data-final-fixes")
end

return muluna_data_category
