---@class RaziRuntimeMergePair
---@field kind string
---@field from string
---@field to string
---@field chain string

---@class RaziRuntimeMergeStats
---@field stacks integer
---@field filters integer
---@field plans integer
---@field left integer
---@field fluids number
---@field fluid_left number
---@field refused integer
---@field spilled integer

---@class RaziRuntimeMergeContext
---@field item_pairs RaziRuntimeMergePair[]
---@field item_pairs_by_from table<string, RaziRuntimeMergePair>
---@field fluid_pairs RaziRuntimeMergePair[]
---@field fluid_pairs_by_from table<string, RaziRuntimeMergePair>
---@field failures table<string, integer>
---@field stats RaziRuntimeMergeStats
---@field seen_entities table<integer|LuaEntity, boolean>
---@field seen_inventories table<LuaInventory, boolean>
---@field seen_grids table<LuaEquipmentGrid, boolean>
---@field seen_fluid_segments table<string, boolean>
---@field seen_linked table<string, boolean>
---@field skip_inventories table<integer|LuaEntity, boolean>

---@alias RaziRuntimeMergeQualityValue LuaItemStack|ItemWithQualityCount|EquipmentWithQualityCounts|ItemFilter|ItemIDAndQualityIDPair|{quality?: string|LuaQualityPrototype}

local M = {}

---@param value any
---@param seen table<any, any>?
local function copy(value, seen)
	if type(value) ~= "table" then
		return value
	end
	seen = seen or {}
	if seen[value] then
		return seen[value]
	end
	local result = {}
	seen[value] = result
	for key, item in pairs(value) do
		result[copy(key, seen)] = copy(item, seen)
	end
	return result
end

M.copy = copy

---@param left any
---@param right any
---@param seen table<any, any>?
local function equal(left, right, seen)
	if left == right then
		return true
	end
	if type(left) ~= "table" or type(right) ~= "table" then
		return false
	end
	seen = seen or {}
	if seen[left] == right then
		return true
	end
	seen[left] = right
	for key, value in pairs(left) do
		if not equal(value, right[key], seen) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

M.equal = equal

---@type defines.inventory[]?
local inventory_ids

---@param maximum defines.inventory
---@return defines.inventory[]
function M.inventories_through(maximum)
	if not inventory_ids then
		inventory_ids = {}
		local seen = {}
		for _, inventory_id in pairs(defines.inventory) do
			if not seen[inventory_id] then
				seen[inventory_id] = true
				inventory_ids[#inventory_ids + 1] = inventory_id
			end
		end
		table.sort(inventory_ids)
	end
	local result = {}
	for _, inventory_id in ipairs(inventory_ids) do
		if inventory_id <= maximum then
			result[#result + 1] = inventory_id
		end
	end
	return result
end

---@param value RaziRuntimeMergeQualityValue?
---@return string
function M.quality_name(value)
	local quality = value and value.quality
	if type(quality) == "string" then
		return quality
	end
	return quality and quality.name or "normal"
end

---@param quality QualityID?
---@return string?
function M.quality_id_name(quality)
	if type(quality) == "string" then
		return quality
	end
	return quality and quality.name or nil
end

---@param item_id ItemID?
---@return string?
function M.item_id_name(item_id)
	if type(item_id) == "string" then
		return item_id
	end
	return item_id and item_id.name or nil
end

---@param filter ItemFilter|ItemWithQualityID|EntityID|AsteroidChunkID?
---@return string?
function M.item_name(filter)
	if type(filter) == "string" then
		return filter
	end
	if not filter then
		return nil
	end
	return M.item_id_name(filter.name)
end

---@param filter LogisticFilter?
---@return string?
function M.logistic_item_name(filter)
	local value = filter and filter.value
	if type(value) ~= "table" or (value.type ~= nil and value.type ~= "item") then
		return nil
	end
	return M.item_id_name(value.name)
end

---@param filter ItemFilter?
---@param from string
---@param to string
---@return ItemFilter?
function M.replace_item_filter(filter, from, to)
	if M.item_name(filter) ~= from then
		return nil
	end
	if type(filter) ~= "table" then
		return to
	end
	local result = copy(filter)
	result.name = to
	return result
end

---@param filter ItemFilter|EntityID|AsteroidChunkID?
---@param from string
---@param to string
---@return ItemFilter|EntityID|AsteroidChunkID?
function M.replace_entity_filter(filter, from, to)
	if M.item_name(filter) ~= from then
		return nil
	end
	if type(filter) ~= "table" then
		return to
	end
	local result = copy(filter)
	result.name = to
	return result
end

---@param filter ItemWithQualityID?
---@param from string
---@param to string
---@return ItemIDAndQualityIDPair?
function M.replace_item_id_quality(filter, from, to)
	if type(filter) ~= "table" or M.item_name(filter) ~= from then
		return nil
	end
	local result = copy(filter)
	result.name = to
	return result
end

---@param filter LogisticFilter
---@param from string
---@param to string
---@return LogisticFilter?
function M.replace_logistic_filter(filter, from, to)
	if M.logistic_item_name(filter) ~= from then
		return nil
	end
	local result = copy(filter)
	result.value.name = to
	return result
end

---@param entity LuaEntity
---@return uint64|LuaEntity
function M.entity_key(entity)
	if entity.unit_number ~= nil then
		return entity.unit_number
	end
	return entity
end

---@generic T
---@param source table<any, T>
---@param less fun(left: T, right: T): boolean
---@return T[]
function M.sorted_values(source, less)
	local result = {}
	for _, value in pairs(source) do
		result[#result + 1] = value
	end
	table.sort(result, less)
	return result
end

---@param context RaziRuntimeMergeContext
---@param from string
---@param amount number?
---@param fluid boolean?
function M.record_failure(context, from, amount, fluid)
	context.failures[from] = (context.failures[from] or 0) + 1
	context.stats.refused = context.stats.refused + 1
	if fluid then
		context.stats.fluid_left = context.stats.fluid_left + (amount or 1)
	else
		context.stats.left = context.stats.left + math.floor(amount or 1)
	end
end

---@param context RaziRuntimeMergeContext
---@param amount integer?
function M.record_manual(context, amount)
	context.stats.left = context.stats.left + (amount or 1)
end

---@param context RaziRuntimeMergeContext
function M.record_stack(context)
	context.stats.stacks = context.stats.stacks + 1
end

---@param context RaziRuntimeMergeContext
function M.record_filter(context)
	context.stats.filters = context.stats.filters + 1
end

---@param context RaziRuntimeMergeContext
---@param amount number
function M.record_fluid(context, amount)
	context.stats.fluids = context.stats.fluids + amount
end

---@param context RaziRuntimeMergeContext
function M.record_plan(context)
	context.stats.plans = context.stats.plans + 1
end

---@param stack LuaItemStack
---@param pair RaziRuntimeMergePair
---@param context RaziRuntimeMergeContext
---@return boolean
function M.try_stack(stack, pair, context)
	if not stack or not stack.valid_for_read or stack.name ~= pair.from then
		return false
	end
	local count = stack.count
	local quality = M.quality_name(stack)
	local replacement = {name = pair.to, count = count, quality = quality}
	if not stack.can_set_stack(replacement) then
		M.record_failure(context, pair.from, count)
		return false
	end
	if not stack.set_stack(replacement) then
		M.record_failure(context, pair.from, count)
		return false
	end
	M.record_stack(context)
	return true
end

return M
