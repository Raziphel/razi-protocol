local glass_recycling = {}
-- Moshine's glass recipe (prototypes/recipes.lua:269-282) gives the recycler glass-recycling. Foliax converts its
-- foliax-glass-recycling in prototypes/mod-compat.lua:103-109, and Nulls K2SO tweaks converts the panel recipe in
-- k2so-tweaks/patches/mods/krastorio2-spaced-out.lua:349-351. These hidden, enabled recipes share kr-glass and the
-- recycling category, so the recycler may choose any one of them.
local competitors = {
	"glass-recycling",
	"foliax-glass-recycling",
	"planetaris-glass-panel-recycling",
}

local function categories(recipe)
	if type(recipe.categories) == "table" then
		return recipe.categories
	end
	return {recipe.category or "crafting"}
end

local function has_category(recipe, wanted)
	for _, category in pairs(categories(recipe)) do
		if category == wanted then
			return true
		end
	end
	return false
end

local function has_same_input_and_category(recipe, reference)
	local ingredients = recipe.ingredients or {}
	if #ingredients ~= 1 then
		return false
	end
	local ingredient = ingredients[1]
	if ingredient.name ~= "kr-glass" or ingredient.amount ~= 1 or (ingredient.type or "item") ~= "item" then
		return false
	end
	for _, category in pairs(categories(recipe)) do
		if has_category(reference, category) then
			return true
		end
	end
	return false
end

local function remove_recipe_links(names)
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and names[effect.recipe]
				and (effect.type == "unlock-recipe" or effect.type == "change-recipe-productivity") then
				table.remove(effects, index)
			end
		end
	end
	for kind, prototypes in pairs(data.raw) do
		if kind ~= "recipe" then
			for _, prototype in pairs(prototypes) do
				if type(prototype) == "table" and names[prototype.fixed_recipe] then
					prototype.fixed_recipe = nil
				end
			end
		end
	end
end

function glass_recycling.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local kept = recipes["kr-glass-recycling"]
	if not kept or not has_category(kept, "recycling") or not has_same_input_and_category(kept, kept) then
		return
	end

	local removed = {}
	for _, name in ipairs(competitors) do
		local recipe = recipes[name]
		if recipe and has_same_input_and_category(recipe, kept) then
			recipes[name] = nil
			removed[name] = true
		end
	end
	remove_recipe_links(removed)
	for _, name in ipairs(competitors) do
		if removed[name] then
			log("razi-protocol: removed " .. name .. " because " .. kept.name .. " already recycles kr-glass")
		end
	end
end

return glass_recycling
