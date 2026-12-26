local M = {}

-- Resources Nauvis keeps with every recommended mod (checked by the FUnit suite nauvis_resources).
M.kept = {
	"coal", "copper-ore", "crude-oil", "iron-ore", "stone", "uranium-ore",
	"kr-rare-metal-ore", "lead-ore", "tin-ore", "titanium-ore", "ei-gold-patch",
}

-- Resources taken off Nauvis when every mod in `mods` is active and the replacement exists.
-- K2 places Imersite and mineral water on Nauvis (Krastorio2/prototypes/updates/set-new-resource-autoplace.lua:19-22).
-- BZ resource prototypes enable their Nauvis placements here (bzzirconium/zircon.lua:6-7; bzcarbon/prototypes/graphite.lua:8-9).
-- ESI places its lead patch on Nauvis (exotic-space-industries-razi/prototypes/electricity_age/drill-deposits.lua:466-473).
-- leftovers: items and recipes that only this deposit feeds, hidden in Factoriopedia together with it.
M.moved = {
	{name = "kr-imersite", mods = {"Krastorio2-spaced-out", "Imersite-Asteroids"}, to = "fulgora"},
	{name = "zircon", mods = {"bzzirconium"}, recipe = "razi-zircon-from-sand"},
	{name = "graphite", mods = {"bzcarbon"}, recipe = "razi-graphite-from-coke"},
	{name = "kr-mineral-water", mods = {"Krastorio2-spaced-out"}, recipe = "razi-mineral-water"},
	-- The lead deposit moves only after the ESI bridge switches this recipe to lead-plate (prototypes/compatibility/exotic-space-industries-razi/metal_bridge.lua:66-88).
	{
		name = "ei-lead-patch",
		mods = {"exotic-space-industries-razi", "bzlead"},
		recipe = "ei-molten-lead-plate",
		ingredient = "lead-plate",
		leftovers = {item = {"ei-lead-chunk"}, recipe = {"ei-lead-ingot", "ei-lead-ingot-metalworks", "ei-lead-chunk-purifier"}},
	},
}

-- active_mods: name -> version; resources, recipes: name -> prototype (data.raw or prototypes.*).
function M.is_moved(entry, active_mods, resource_prototypes, recipes)
	if type(entry) ~= "table" then
		return false
	end

	for _, mod_name in ipairs(entry.mods or {}) do
		if not (active_mods and active_mods[mod_name]) then
			return false
		end
	end

	local resource = resource_prototypes and resource_prototypes[entry.name]
	if not resource or resource.type ~= "resource" then
		return false
	end

	if not entry.recipe then
		return true
	end

	local recipe = recipes and recipes[entry.recipe]
	if not recipe then
		return false
	end
	if not entry.ingredient then
		return true
	end

	for _, ingredient in pairs(recipe.ingredients or {}) do
		if type(ingredient) == "table" and ingredient.name == entry.ingredient
			and (ingredient.type == nil or ingredient.type == "item") then
			return true
		end
	end

	return false
end

return M
