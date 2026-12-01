local red_only_category = {}

-- Iridescent Industry lets the red voidworks make a list of ordinary recipes (prototypes/voidworks-red.lua:37-45,
-- "optical-fiber" among them) by appending "voidcrafting-red" to their categories (:7-15). It copies rec.categories
-- first, and a recipe that leaves the field out, which means the default "crafting", ends up with "voidcrafting-red"
-- alone. Bz Silicon's optical-fiber is such a recipe (prototypes/optical-fiber.lua:20-26): the fibre needed by the
-- combinators, beacons, the cryogenic plant, quantum processors and the K2 advanced lab is then made in the red
-- voidworks only, about 265 technologies past fiber-optics.
-- An ordinary recipe whose only category is "voidcrafting-red" gets "crafting" back in front of it. Iridescent
-- Industry's own recipes (s6x*) are left as they are.
local RED = "voidcrafting-red"
local OWN_PREFIX = "s6x"

-- True when the recipe lists the red voidworks category and nothing else.
local function is_red_only(recipe)
	local categories = recipe.categories
	return type(categories) == "table" and #categories == 1 and categories[1] == RED
end

function red_only_category.data_final_fixes()
	if not mods["IridescentIndustry"] then
		return
	end
	for name, recipe in pairs(data.raw.recipe or {}) do
		if string.sub(name, 1, #OWN_PREFIX) ~= OWN_PREFIX and is_red_only(recipe) then
			recipe.categories = {"crafting", RED}
			log("razi-protocol: " .. name .. " is crafted by hand and in assemblers again, not only in the red voidworks")
		end
	end
end

return red_only_category
