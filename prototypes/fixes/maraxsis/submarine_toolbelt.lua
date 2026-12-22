local submarine_toolbelt = {}

-- Maraxsis 1.43.2 puts this hidden equipment in the grid during a dive (scripts/submarine.lua:239-240),
-- but copies its category only from armor (prototypes/entity/submarine.lua:435-440); K2SO replaces both
-- submarine grids with vehicle categories (xy-k2so-enhancements-nulls-fork 0.8.6/fixes/vehicle.lua:3-4).
-- Remove this workaround after Maraxsis fixes issue #91.
function submarine_toolbelt.data_final_fixes()
	if not (mods and mods["maraxsis"] and data.raw["inventory-bonus-equipment"] and data.raw["equipment-grid"]) then
		return
	end
	local equipment = data.raw["inventory-bonus-equipment"]["maraxsis-toolbelt-equipment"]
	if not (equipment and type(equipment.categories) == "table") then
		return
	end

	local categories = equipment.categories
	local existing = {}
	for _, category in pairs(categories) do
		existing[category] = true
	end
	for _, grid_name in ipairs({"maraxsis-diesel-submarine-equipment-grid", "maraxsis-nuclear-submarine-equipment-grid"}) do
		local grid = data.raw["equipment-grid"][grid_name]
		for _, category in ipairs(grid and grid.equipment_categories or {}) do
			if not existing[category] then
				table.insert(categories, category)
				existing[category] = true
				log("razi-protocol: maraxsis-toolbelt-equipment also takes " .. category)
			end
		end
	end
end

return submarine_toolbelt
