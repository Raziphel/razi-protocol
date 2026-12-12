local glass_recycling = {}
-- Without AAI Industry, Krastorio 2's glass recycler recycles glass into itself.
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
	return {"crafting"}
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

local function self_recycling(recipe)
	local results = recipe.results or {}
	if #results ~= 1 then
		return false
	end
	local result = results[1]
	return (result.type or "item") == "item" and result.name == "kr-glass" and result.amount == 1
		and result.independent_probability == 0.25 and result.extra_count_fraction == nil
		and result.amount_min == nil and result.amount_max == nil
end

local function quarter_glass_sand()
	local recipe = data.raw.recipe["kr-glass"]
	local ingredients, results = recipe and recipe.ingredients or {}, recipe and recipe.results or {}
	if #ingredients ~= 1 or #results ~= 1 then
		return nil
	end
	local ingredient, result = ingredients[1], results[1]
	if type(ingredient) ~= "table" or type(result) ~= "table" then
		return nil
	end
	if (ingredient.type or "item") ~= "item" or ingredient.name ~= "kr-sand"
		or (result.type or "item") ~= "item" or result.name ~= "kr-glass" then
		return nil
	end
	local input = ingredient.amount or 0
	local output = result.amount or 0
	if input <= 0 or output <= 0 then
		return nil
	end
	return input / output / 4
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
	if self_recycling(kept) then
		local fraction = quarter_glass_sand()
		if not fraction then
			log("razi-protocol: kept kr-glass-recycling and competitors; kr-glass recipe has an unexpected form")
			return
		end
		local amount = math.floor(fraction)
		kept.results = {{type = "item", name = "kr-sand", amount = amount,
			extra_count_fraction = fraction - amount}}
		if kept.results[1].extra_count_fraction == 0 then
			kept.results[1].extra_count_fraction = nil
		end
		log("razi-protocol: kr-glass-recycling returns " .. fraction .. " kr-sand instead of the glass itself")
		local glass_ingredient = kept.ingredients and kept.ingredients[1]
		-- Factorio's recycler marks this input ignored by production statistics (data/recycler/recycling.lua:262).
		if glass_ingredient and glass_ingredient.ignored_by_stats == 1 then
			glass_ingredient.ignored_by_stats = nil
			log("razi-protocol: kr-glass-recycling counts its kr-glass input in production statistics")
		end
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
