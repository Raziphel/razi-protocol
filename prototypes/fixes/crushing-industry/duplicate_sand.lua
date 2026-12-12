local duplicate_sand = {}

-- Crushing Industry's prototypes/sand.lua:28-43 makes two sand from one stone and returns a stone byproduct. Its
-- api.lua:31-41 sets the byproduct probability and productivity flags. K2SO's
-- prototypes/final-fixes/enforce-k2-items.lua:3-42 rewrites the result to kr-sand, beside K2's own recipe.

local function is_item(entry, name)
	return entry and (entry.type or "item") == "item" and entry.name == name
end

local function matches_original(recipe)
	local ingredients = recipe.ingredients or {}
	local results = recipe.results or {}
	if #ingredients ~= 1 or #results ~= 2 then
		return false
	end
	local ingredient = ingredients[1]
	if not is_item(ingredient, "stone") or ingredient.amount ~= 1 then
		return false
	end
	local sand, stone
	for _, result in ipairs(results) do
		if is_item(result, "kr-sand") and result.amount == 2 and not sand then
			sand = true
		elseif is_item(result, "stone") and result.amount == 1 and result.independent_probability == 0.05
			and result.ignored_by_productivity == 1 and not stone then
			stone = true
		else
			return false
		end
	end
	return sand and stone
end

local function remove_unlocks(name)
	local removed = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and effect.type == "unlock-recipe" and effect.recipe == name then
				table.remove(effects, index)
				removed = removed + 1
			end
		end
	end
	return removed
end

function duplicate_sand.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local retired = recipes.sand
	if not retired or not recipes["kr-sand"] or not matches_original(retired) then
		return
	end
	retired.enabled = false
	retired.hidden = true
	retired.hidden_in_factoriopedia = true
	local unlocks = remove_unlocks("sand")
	log("razi-protocol: replaced recipe sand with kr-sand; removed " .. unlocks .. " unlocks")
end

return duplicate_sand
