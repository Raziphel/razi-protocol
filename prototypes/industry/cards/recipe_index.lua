local recipe_index = {}

local function result_name(result)
	if type(result) ~= "table" then return result end
	local kind = result.type
	if not kind and (result[1] == "item" or result[1] == "fluid") then
		kind = result[1]
	end
	if kind and kind ~= "item" then return nil end
	if result.name then return result.name end
	if result[1] == "item" then return result[2] end
	return result[1]
end

local function ingredient_name(ingredient)
	if not ingredient then return nil end
	local kind = ingredient.type
	local name = ingredient.name
	if not kind and (ingredient[1] == "item" or ingredient[1] == "fluid") then
		kind = ingredient[1]
		name = name or ingredient[2]
	else
		name = name or ingredient[1]
	end
	if kind and kind ~= "item" then return nil end
	return type(name) == "string" and name or nil
end

local function add_product(index, product, name, recipe)
	if type(product) ~= "string" then return end
	local entries = index[product]
	if not entries then
		entries = {}
		index[product] = entries
	end
	entries[#entries + 1] = {name = name, recipe = recipe}
end

local function index_variant(index, name, recipe, prototype, seen)
	if not prototype then return end
	local function add(result)
		local product = result_name(result)
		if product and not seen[product] then
			seen[product] = true
			add_product(index, product, name, recipe)
		end
	end
	add(prototype.result)
	for _, result in ipairs(prototype.results or {}) do add(result) end
end

-- Each product's recipes stay in recipe-name order, independent of table iteration order.
function recipe_index.build(recipes)
	local ordered = {}
	for name, recipe in pairs(recipes or {}) do
		ordered[#ordered + 1] = {name = name, recipe = recipe}
	end
	table.sort(ordered, function(left, right) return left.name < right.name end)

	local index = {}
	for _, entry in ipairs(ordered) do
		local seen = {}
		index_variant(index, entry.name, entry.recipe, entry.recipe, seen)
		index_variant(index, entry.name, entry.recipe, entry.recipe.normal, seen)
		index_variant(index, entry.name, entry.recipe, entry.recipe.expensive, seen)
	end
	return index
end

function recipe_index.consumes(recipe, item)
	if not recipe then return false end
	for _, variant in ipairs({recipe, recipe.normal or {}, recipe.expensive or {}}) do
		for _, ingredient in ipairs(variant.ingredients or {}) do
			if ingredient_name(ingredient) == item then return true end
		end
	end
	return false
end

return recipe_index
