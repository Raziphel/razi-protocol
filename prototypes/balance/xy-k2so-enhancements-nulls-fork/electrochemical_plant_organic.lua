local electrochemical_plant_organic = {}

-- xy-k2so-enhancements-nulls-fork gives the electrochemical plant the crafting category "organic" on purpose
-- (patches/entity.lua:42, "this biolab is way too annoying"), so the plant makes the recipes of the biochamber without
-- the nutrients that the biochamber burns to work, and the biochamber has no reason to exist. This is a decision of this
-- mod, not a mistake of that one: the category is taken away again and the plant keeps its other categories. Rabbasca
-- copies it to harene-infused-electrochemical-plant before this pass (planet-rabbasca/data-final-fixes.lua:39).
function electrochemical_plant_organic.data_final_fixes()
	local machines = data.raw["assembling-machine"] or {}
	for _, name in ipairs({"electrochemical-plant", "harene-infused-electrochemical-plant"}) do
		local categories = machines[name] and machines[name].crafting_categories or {}
		for index = #categories, 1, -1 do
			if categories[index] == "organic" then
				table.remove(categories, index)
				log("razi-protocol: " .. name .. " no longer makes organic recipes")
			end
		end
	end
end

return electrochemical_plant_organic
