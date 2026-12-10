local common = require("scripts.migration.runtime_merges.common")

---@class RaziLogisticGroupType
---@field name string
---@field value defines.logistic_group_type

local M = {}

---@param left LogisticFilter?
---@param right LogisticFilter?
---@return boolean
local function same_value(left, right)
	local left_value, right_value = left and left.value, right and right.value
	if not left_value or not right_value then
		return false
	end
	return left_value.type == right_value.type
		and common.item_id_name(left_value.name) == common.item_id_name(right_value.name)
		and common.quality_id_name(left_value.quality) == common.quality_id_name(right_value.quality)
		and (left_value.comparator or "=") == (right_value.comparator or "=")
end

---@param left LogisticFilter
---@param right LogisticFilter
---@return boolean
local function same_delivery(left, right)
	return left.import_from == right.import_from
		and left.request_from == right.request_from
		and left.minimum_delivery_count == right.minimum_delivery_count
end

---@param existing LogisticFilter
---@param incoming LogisticFilter
---@return LogisticFilter
local function merged_filter(existing, incoming)
	local result = common.copy(existing)
	result.min = (existing.min or 0) + (incoming.min or 0)
	if existing.max == nil or incoming.max == nil then
		result.max = nil
	else
		result.max = existing.max + incoming.max
	end
	return result
end

---@param filter LogisticFilter?
---@param context RaziRuntimeMergeContext
---@return RaziRuntimeMergePair?
local function source_pair(filter, context)
	local name = common.logistic_item_name(filter)
	return name and context.item_pairs_by_from[name] or nil
end

---@param slot LogisticFilter?
---@param name string
---@return boolean
local function slot_has_name(slot, name)
	return common.logistic_item_name(slot) == name
end

---@param filters LogisticFilter[]?
---@param context RaziRuntimeMergeContext
local function count_manual_filters(filters, context)
	for _, filter in ipairs(filters or {}) do
		if source_pair(filter, context) then
			common.record_manual(context)
		end
	end
end

---@param section LuaLogisticSection
---@param source_index integer
---@param pair RaziRuntimeMergePair
---@param replacement LogisticFilter
---@return integer?, boolean?
local function find_target_slot(section, source_index, pair, replacement)
	local compatible, incompatible
	for index = 1, section.filters_count do
		if index ~= source_index then
			local candidate = section.get_slot(index)
			if slot_has_name(candidate, pair.to) and same_value(candidate, replacement) then
				if same_delivery(candidate, replacement) then
					compatible = compatible or index
				else
					incompatible = true
				end
			end
		end
	end
	return compatible, incompatible
end

---@param section LuaLogisticSection
---@param source_index integer
---@param target_index integer
---@param original_target LogisticFilter
---@param pair RaziRuntimeMergePair
---@param context RaziRuntimeMergeContext
---@return boolean
local function clear_source_slot(section, source_index, target_index, original_target, pair, context)
	section.clear_slot(source_index)
	local remaining = section.get_slot(source_index)
	if not remaining or not remaining.value then
		common.record_filter(context)
		return true
	end

	-- A silent clear failure must not leave the merged count in both slots.
	section.set_slot(target_index, original_target)
	common.record_failure(context, pair.from)
	return false
end

---@param section LuaLogisticSection
---@param source_index integer
---@param pair RaziRuntimeMergePair
---@param context RaziRuntimeMergeContext
local function update_section_slot(section, source_index, pair, context)
	local source = section.get_slot(source_index)
	if not slot_has_name(source, pair.from) then
		return
	end
	local replacement = common.replace_logistic_filter(source, pair.from, pair.to)
	if not replacement then
		common.record_failure(context, pair.from)
		return
	end
	local target_index, incompatible = find_target_slot(section, source_index, pair, replacement)
	if target_index then
		local original_target = section.get_slot(target_index)
		local combined = merged_filter(original_target, replacement)
		section.set_slot(target_index, combined)
		if not common.equal(section.get_slot(target_index), combined) then
			common.record_failure(context, pair.from)
			return
		end
		clear_source_slot(section, source_index, target_index, original_target, pair, context)
	elseif incompatible then
		common.record_manual(context)
	else
		section.set_slot(source_index, replacement)
		if common.equal(section.get_slot(source_index), replacement) then
			common.record_filter(context)
		else
			common.record_failure(context, pair.from)
		end
	end
end

---@param section LuaLogisticSection
---@param context RaziRuntimeMergeContext
local function process_section(section, context)
	if not section.is_manual then
		count_manual_filters(section.filters, context)
		return
	end

	local source_indices = {}
	for index = 1, section.filters_count do
		if source_pair(section.get_slot(index), context) then
			source_indices[#source_indices + 1] = index
		end
	end
	table.sort(source_indices, function(left, right)
		return left > right
	end)
	for _, index in ipairs(source_indices) do
		local pair = source_pair(section.get_slot(index), context)
		if pair then
			update_section_slot(section, index, pair, context)
		end
	end
end

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
local function process_entity_sections(entity, context)
	if not entity.get_logistic_point then
		return
	end
	local result = entity.get_logistic_point()
	if not result then
		return
	end
	local points = {}
	if result.sections ~= nil then
		points[1] = result
	else
		for _, point in pairs(result) do
			points[#points + 1] = point
		end
		table.sort(points, function(left, right)
			return left.logistic_member_index < right.logistic_member_index
		end)
	end
	for _, point in ipairs(points) do
		for index = 1, point.sections_count do
			local section = point.get_section and point.get_section(index) or nil
			if section and section.group == "" and entity.type ~= "constant-combinator" then
				process_section(section, context)
			end
		end
	end
end

---@param filters LogisticFilter[]?
---@param context RaziRuntimeMergeContext
---@return LogisticFilter[], RaziRuntimeMergePair[]
local function process_saved_filter_list(filters, context)
	local result = common.copy(filters or {})
	local changes = {}
	for source_index = #result, 1, -1 do
		local source = result[source_index]
		local pair = source_pair(source, context)
		if pair then
			local replacement = common.replace_logistic_filter(source, pair.from, pair.to)
			if replacement then
				local target_index, incompatible
				for index, candidate in ipairs(result) do
					if index ~= source_index and slot_has_name(candidate, pair.to)
						and same_value(candidate, replacement)
					then
						if same_delivery(candidate, replacement) then
							target_index = target_index or index
						else
							incompatible = true
						end
					end
				end
				if target_index then
					result[target_index] = merged_filter(result[target_index], replacement)
					table.remove(result, source_index)
					changes[#changes + 1] = pair
				elseif incompatible then
					common.record_manual(context)
				else
					result[source_index] = replacement
					changes[#changes + 1] = pair
				end
			else
				common.record_failure(context, pair.from)
			end
		end
	end
	return result, changes
end

---@param holder LuaEntity|LuaPlayer
---@param property string
---@param context RaziRuntimeMergeContext
local function process_saved_bundle(holder, property, context)
	local bundle = holder[property]
	if not bundle or not bundle.sections then
		return
	end
	local replacement = common.copy(bundle)
	local changes = {}
	for _, section in ipairs(replacement.sections) do
		if section.filters then
			local filters, filter_changes = process_saved_filter_list(section.filters, context)
			section.filters = filters
			for _, pair in ipairs(filter_changes) do
				changes[#changes + 1] = pair
			end
		end
	end
	if #changes == 0 then
		return
	end
	holder[property] = replacement
	if common.equal(holder[property], replacement) then
		for _ = 1, #changes do
			common.record_filter(context)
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
		process_entity_sections(entity, context)
		if entity.type == "infinity-container" then
			process_saved_bundle(entity, "saved_request_filters", context)
			process_saved_bundle(entity, "saved_storage_filters", context)
		end
	end
end

---@param players LuaPlayer[]
---@param context RaziRuntimeMergeContext
function M.process_players(players, context)
	for _, player in ipairs(players) do
		process_saved_bundle(player, "saved_logistic_filters", context)
	end
end

---@return RaziLogisticGroupType[]
local function group_types()
	local result = {}
	for name, value in pairs(defines.logistic_group_type) do
		result[#result + 1] = {name = name, value = value}
	end
	table.sort(result, function(left, right)
		return left.value < right.value
	end)
	return result
end

---@param forces LuaForce[]
---@param context RaziRuntimeMergeContext
local function process_groups(forces, context)
	local processed = {}
	---@param left LuaLogisticSection
	---@param right LuaLogisticSection
	---@return boolean
	local function member_less(left, right)
		local left_owner, right_owner = left.owner, right.owner
		local left_id = left_owner and left_owner.unit_number or 0
		local right_id = right_owner and right_owner.unit_number or 0
		if left_id ~= right_id then
			return left_id < right_id
		end
		return left.index < right.index
	end
	for _, force in ipairs(forces) do
		for _, group_type in ipairs(group_types()) do
			local names = force.get_logistic_groups(group_type.value)
			table.sort(names)
			for _, name in ipairs(names) do
				local key = tostring(force.index) .. ":" .. tostring(group_type.value) .. ":" .. name
				if not processed[key] then
					processed[key] = true
					local group = force.get_logistic_group(name, group_type.value)
					local members = group and common.sorted_values(group.members, member_less) or {}
					local manual
					for _, section in ipairs(members) do
						if section.is_manual then
							manual = section
							break
						end
					end
					if manual then
						process_section(manual, context)
					else
						count_manual_filters(group and group.filters, context)
					end
				end
			end
		end
	end
end

M.process_groups = process_groups

return M
