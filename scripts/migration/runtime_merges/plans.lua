local common = require("scripts.migration.runtime_merges.common")

local M = {}

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
local function rewrite_insert_plan(entity, context)
	local plan = entity.insert_plan
	if not plan or #plan == 0 then
		return
	end
	local updated = common.copy(plan)
	local changes = {}
	for _, entry in ipairs(updated) do
		local pair = entry.id and context.item_pairs_by_from[common.item_id_name(entry.id.name)]
		if pair then
			entry.id.name = pair.to
			changes[#changes + 1] = pair
		end
	end
	if #changes == 0 then
		return
	end
	entity.insert_plan = updated
	if common.equal(entity.insert_plan, updated) then
		for _ = 1, #changes do
			common.record_plan(context)
		end
	else
		for _, pair in ipairs(changes) do
			common.record_failure(context, pair.from)
		end
	end
end

---@param target LuaEntity
---@param items ItemInventoryPositions
---@param pair RaziRuntimeMergePair
---@param quality string
---@return boolean
local function matching_inventory_positions(target, items, pair, quality)
	local positions = items.in_inventory
	if not positions or #positions == 0 then
		return false
	end
	for _, position in ipairs(positions) do
		local inventory = target.get_inventory(position.inventory)
		local stack = inventory and inventory[position.stack + 1]
		if not stack or not stack.valid_for_read or stack.name ~= pair.to
			or common.quality_name(stack) ~= quality or stack.count < (position.count or 1)
		then
			return false
		end
	end
	return true
end

---@param target LuaEntity
---@param items ItemInventoryPositions
---@param pair RaziRuntimeMergePair
---@param quality string
---@return boolean
local function matching_grid_count(target, items, pair, quality)
	local count = items.grid_count or 0
	if count == 0 then
		return true
	end
	local grid = target.grid
	if not grid then
		return false
	end
	local total = 0
	for _, item in ipairs(grid.get_contents()) do
		if item.name == pair.to and common.quality_name(item) == quality then
			total = total + item.count
		end
	end
	return total >= count
end

---@param target LuaEntity?
---@param entry BlueprintInsertPlan
---@param pair RaziRuntimeMergePair
---@return boolean
local function target_contains_plan(target, entry, pair)
	if not target or target.valid == false or not entry.items then
		return false
	end
	local quality = common.quality_name({quality = entry.id.quality})
	return matching_inventory_positions(target, entry.items, pair, quality)
		and matching_grid_count(target, entry.items, pair, quality)
end

---@param proxy LuaEntity
---@param context RaziRuntimeMergeContext
local function rewrite_removal_plan(proxy, context)
	local plan = proxy.removal_plan
	if not plan or #plan == 0 then
		return
	end
	local target = proxy.proxy_target
	local updated = common.copy(plan)
	local changes = {}
	for _, entry in ipairs(updated) do
		local pair = entry.id and context.item_pairs_by_from[common.item_id_name(entry.id.name)]
		if pair then
			if target_contains_plan(target, entry, pair) then
				entry.id.name = pair.to
				changes[#changes + 1] = pair
			else
				common.record_manual(context)
			end
		end
	end
	if #changes == 0 then
		return
	end
	proxy.removal_plan = updated
	if common.equal(proxy.removal_plan, updated) then
		for _ = 1, #changes do
			common.record_plan(context)
		end
	else
		for _, pair in ipairs(changes) do
			common.record_failure(context, pair.from)
		end
	end
end

---@param entities LuaEntity[]
---@param context RaziRuntimeMergeContext
function M.process_entities(entities, context)
	for _, entity in ipairs(entities) do
		if entity.type == "entity-ghost" or entity.type == "item-request-proxy" then
			rewrite_insert_plan(entity, context)
		end
		if entity.type == "item-request-proxy" then
			rewrite_removal_plan(entity, context)
		end
	end
end

return M
