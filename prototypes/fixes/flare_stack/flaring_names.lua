local display_names = require("prototypes.fixes.common.display_names")

local flaring_names = {}

-- Flare Stack 4.3.1 data-final-fixes.lua:59 sets a generated recipe name to the fluid id plus " flaring", without a
-- locale key, so the internal fluid name is shown in every language.
function flaring_names.data_final_fixes()
	if not (mods and mods["Flare Stack"]) then
		return
	end

	local recipes = data.raw.recipe or {}
	local changed = 0
	for name, fluid in pairs(data.raw.fluid or {}) do
		local recipe = recipes[name .. "-flaring"]
		if recipe and recipe.localised_name == name .. " flaring" then
			recipe.localised_name = {"recipe-name.razi-flaring", display_names.fluid(fluid)}
			changed = changed + 1
		end
	end

	if changed > 0 then
		log("razi-protocol: " .. changed .. " flaring recipes of Flare Stack show the names of their fluids")
	end
end

return flaring_names
