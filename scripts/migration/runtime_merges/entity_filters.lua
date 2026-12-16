local common = require("scripts.migration.runtime_merges.common")

local M = {}

---@param stack LuaItemStack
---@param context RaziRuntimeMergeContext
local function process_stack(stack, context)
	if not stack or not stack.valid_for_read then
		return
	end
	local pair = context.item_pairs_by_from[stack.name]
	if pair then
		common.try_stack(stack, pair, context)
	end
end

---@param entity LuaEntity
---@return boolean
local function has_item_filter_slots(entity)
	if entity.type == "inserter" or entity.type == "loader" or entity.type == "loader-1x1" then
		return true
	end
	return entity.type == "entity-ghost"
		and (entity.ghost_type == "inserter" or entity.ghost_type == "loader" or entity.ghost_type == "loader-1x1")
	end

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
local function replace_entity_filters(entity, context)
	if not has_item_filter_slots(entity) then
		return
	end
	local count = entity.filter_slot_count or 0
	if count == 0 then
		return
	end
	for index = 1, count do
		local filter = entity.get_filter(index)
		local pair = filter and context.item_pairs_by_from[common.item_name(filter)]
		if pair then
			local replacement = common.replace_entity_filter(filter, pair.from, pair.to)
			entity.set_filter(index, replacement)
			if common.equal(entity.get_filter(index), replacement) then
				common.record_filter(context)
			else
				common.record_failure(context, pair.from)
			end
		end
	end
end

---@param entity LuaEntity
---@param property string
---@param context RaziRuntimeMergeContext
local function replace_property_filter(entity, property, context)
	local filter = entity[property]
	if not filter then
		return
	end
	local pair = context.item_pairs_by_from[common.item_name(filter)]
	if not pair then
		return
	end
	local replacement
	if property == "storage_filter" then
		replacement = common.replace_item_id_quality(filter, pair.from, pair.to)
	else
		replacement = common.replace_item_filter(filter, pair.from, pair.to)
	end
	entity[property] = replacement
	if common.equal(entity[property], replacement) then
		common.record_filter(context)
	else
		common.record_failure(context, pair.from)
	end
end

---@param entity LuaEntity
---@return boolean
local function is_storage_mode(entity)
	if entity.type ~= "logistic-container" and entity.type ~= "infinity-container" then
		return false
	end
	local mode = entity.prototype and entity.prototype.logistic_mode
	local override = entity.type == "infinity-container" and entity.override_logistic_mode or nil
	local logistic_modes = defines.logistic_mode or {}
	if override ~= nil and override ~= logistic_modes.none then
		return override == logistic_modes.storage
	end
	return mode == "storage"
end

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
local function process_infinity_filters(entity, context)
	if entity.type ~= "infinity-container" and entity.type ~= "infinity-cargo-wagon" then
		return
	end
	local filters = entity.infinity_container_filters
	if not filters or #filters == 0 then
		return
	end
	local updated = common.copy(filters)
	local changed = {}
	for index, filter in ipairs(updated) do
		local pair = context.item_pairs_by_from[common.item_id_name(filter.name)]
		if pair then
			filter.name = pair.to
			changed[#changed + 1] = {index = index, pair = pair}
		end
	end
	if not next(changed) then
		return
	end
	entity.infinity_container_filters = updated
	local actual = entity.infinity_container_filters
	for _, change in ipairs(changed) do
		local index, pair = change.index, change.pair
		if common.equal(actual[index], updated[index]) then
			common.record_filter(context)
		else
			common.record_failure(context, pair.from)
		end
	end
end

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
local function process_ghost_filters(entity, context)
	if entity.type ~= "entity-ghost" then
		return
	end
	local prototype = entity.ghost_prototype
	if prototype.object_name == "LuaTilePrototype" then
		return
	end
	---@cast prototype LuaEntityPrototype
	local maximum = entity.get_max_inventory_index()
	for _, inventory_id in ipairs(common.inventories_through(maximum)) do
		local size = prototype.get_inventory_size(inventory_id, entity.quality) or 0
		-- get_inventory_filter raises for an inventory without filters, and a ghost has no inventory to ask first.
		if size > 0 and pcall(entity.get_inventory_filter, inventory_id, 1) then
			for index = 1, size do
				local current = entity.get_inventory_filter(inventory_id, index)
				for _, pair in ipairs(context.item_pairs) do
					local replacement = common.replace_item_filter(current, pair.from, pair.to)
					if replacement then
						local accepted = entity.set_inventory_filter(inventory_id, index, replacement)
						if accepted then
							common.record_filter(context)
						else
							common.record_failure(context, pair.from)
						end
						break
					end
				end
			end
		end
	end
end

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
local function process_entity_filters(entity, context)
	if entity.type == "splitter" or entity.type == "lane-splitter" then
		replace_property_filter(entity, "splitter_filter", context)
	end
	if is_storage_mode(entity) then
		replace_property_filter(entity, "storage_filter", context)
	end
	process_infinity_filters(entity, context)
	replace_entity_filters(entity, context)
end

---@param entities LuaEntity[]
---@param context RaziRuntimeMergeContext
function M.process_entities(entities, context)
	for _, entity in ipairs(entities) do
		if entity.type == "inserter" and entity.held_stack then
			process_stack(entity.held_stack, context)
		elseif entity.type == "item-entity" then
			process_stack(entity.stack, context)
		end
		process_ghost_filters(entity, context)
		process_entity_filters(entity, context)
	end
end

return M
