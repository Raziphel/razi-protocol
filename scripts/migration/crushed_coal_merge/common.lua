local M = {}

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

function M.quality_name(value)
	local quality = value and value.quality
	if type(quality) == "string" then
		return quality
	end
	return quality and quality.name or "normal"
end

function M.item_name(filter)
	if type(filter) == "string" then
		return filter
	end
	if type(filter) ~= "table" then
		return nil
	end
	return filter.name
end

function M.logistic_item_name(filter)
	local value = filter and filter.value
	if type(value) ~= "table" or (value.type ~= nil and value.type ~= "item") then
		return nil
	end
	return value.name
end

function M.replace_item_filter(filter, from, to)
	if type(filter) == "string" then
		if filter == from then
			return to
		end
		return nil
	end
	if type(filter) ~= "table" or filter.name ~= from then
		return nil
	end
	local result = copy(filter)
	result.name = to
	return result
end

function M.replace_logistic_filter(filter, from, to)
	if M.logistic_item_name(filter) ~= from then
		return nil
	end
	local result = copy(filter)
	result.value.name = to
	return result
end

function M.entity_key(entity)
	if entity.unit_number ~= nil then
		return entity.unit_number
	end
	return entity
end

function M.sorted_values(source, less)
	local result = {}
	for _, value in pairs(source) do
		result[#result + 1] = value
	end
	table.sort(result, less)
	return result
end

function M.record_failure(context, from, amount)
	context.failures[from] = (context.failures[from] or 0) + 1
	context.stats.refused = context.stats.refused + 1
	context.stats.left = context.stats.left + (amount or 1)
end

function M.record_manual(context, amount)
	context.stats.left = context.stats.left + (amount or 1)
end

function M.record_stack(context)
	context.stats.stacks = context.stats.stacks + 1
end

function M.record_filter(context)
	context.stats.filters = context.stats.filters + 1
end

function M.record_plan(context)
	context.stats.plans = context.stats.plans + 1
end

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
