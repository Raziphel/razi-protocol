local rubia_compat_pipe = {}

---@param left table
---@param right table
---@return boolean
local function same_entry(left, right)
	return (left.type or "item") == (right.type or "item") and left.name == right.name
		and left.amount == right.amount and left.amount_min == right.amount_min and left.amount_max == right.amount_max
		and left.probability == right.probability and left.percent == right.percent
		and left.temperature == right.temperature and left.minimum_temperature == right.minimum_temperature
		and left.maximum_temperature == right.maximum_temperature and left.fluidbox_index == right.fluidbox_index
		and left.catalyst_amount == right.catalyst_amount
		and left.ignored_by_productivity == right.ignored_by_productivity
		and left.ignored_by_stats == right.ignored_by_stats
end

---@param left table|nil
---@param right table|nil
---@return boolean
local function same_ingredients(left, right)
	if type(left) ~= "table" or type(right) ~= "table" or #left ~= #right then
		return false
	end

	local matched = {}
	for _, ingredient in ipairs(left) do
		local found
		for index, candidate in ipairs(right) do
			if not matched[index] and type(ingredient) == "table" and type(candidate) == "table"
				and same_entry(ingredient, candidate) then
				matched[index] = true
				found = true
				break
			end
		end
		if not found then
			return false
		end
	end

	return true
end

---@return nil
function rubia_compat_pipe.data_final_fixes()
	local recipes = data and data.raw and data.raw.recipe or {}
	local rubia_recipe = recipes["rubia-compat-pipe"]
	if not rubia_recipe then
		log("razi-protocol: rubia-compat-pipe kept: recipe missing")
		return
	end

	local pipe = recipes.pipe
	if not pipe then
		log("razi-protocol: rubia-compat-pipe kept: pipe recipe missing")
		return
	end
	if pipe.hidden == true then
		log("razi-protocol: rubia-compat-pipe kept: pipe is hidden")
		return
	end
	if not same_ingredients(pipe.ingredients, rubia_recipe.ingredients) then
		log("razi-protocol: rubia-compat-pipe kept: pipe needs other ingredients")
		return
	end

	local already_hidden = rubia_recipe.hidden == true and rubia_recipe.enabled == false
	require("prototypes.balance.common.hide_recipes").hide({ "rubia-compat-pipe" })
	if already_hidden then
		log("razi-protocol: rubia-compat-pipe kept: already hidden")
	end
end

return rubia_compat_pipe
