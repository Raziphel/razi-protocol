local gold_crushing_duplicate = {}

---@param left table|nil
---@param right table|nil
---@return boolean
local function same_categories(left, right)
	if type(left) ~= "table" or type(right) ~= "table" or #left ~= #right then
		return false
	end

	local matched = {}
	for _, category in ipairs(left) do
		local found
		for index, candidate in ipairs(right) do
			if not matched[index] and category == candidate then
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
local function same_entries(left, right)
	if type(left) ~= "table" or type(right) ~= "table" or #left ~= #right then
		return false
	end

	local matched = {}
	for _, entry in ipairs(left) do
		local found
		for index, candidate in ipairs(right) do
			if not matched[index] and type(entry) == "table" and type(candidate) == "table"
				and same_entry(entry, candidate) then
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
function gold_crushing_duplicate.data_final_fixes()
	local recipes = data and data.raw and data.raw.recipe or {}
	local duplicate = recipes["ei-crushed-gold-plate"]
	if not duplicate then
		log("razi-protocol: ei-crushed-gold-plate kept: recipe missing")
		return
	end

	local gold = recipes["ei-crushed-gold"]
	if not gold then
		log("razi-protocol: ei-crushed-gold-plate kept: ei-crushed-gold is missing")
		return
	end
	if gold.hidden == true then
		log("razi-protocol: ei-crushed-gold-plate kept: ei-crushed-gold is hidden")
		return
	end
	if not same_categories(gold.categories, duplicate.categories)
		or not same_entries(gold.ingredients, duplicate.ingredients)
		or not same_entries(gold.results, duplicate.results) then
		log("razi-protocol: ei-crushed-gold-plate kept: ei-crushed-gold-plate differs")
		return
	end

	local already_hidden = duplicate.hidden == true and duplicate.enabled == false
	require("prototypes.balance.common.hide_recipes").hide({ "ei-crushed-gold-plate" })
	if already_hidden then
		log("razi-protocol: ei-crushed-gold-plate kept: already hidden")
	end
end

return gold_crushing_duplicate
