local common = require("scripts.migration.runtime_merges.common")

local M = {}

---@param filter FluidFilter?
---@return string?
local function filter_name(filter)
	if type(filter) == "string" then
		return filter
	end
	if not filter then
		return nil
	end
	local fluid_filter = filter --[[@as any]]
	return fluid_filter.name
end

---@param entity LuaEntity
---@return integer
local function fluid_storage_count(entity)
	return entity.fluids_count or 0
end

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
local function process_filters(entity, context)
	for index = 1, fluid_storage_count(entity) do
		local filter = entity.get_fluid_filter(index)
		local pair = context.fluid_pairs_by_from[filter_name(filter)]
		if pair then
			-- Runtime 2.1.25 expects the index first; the API reference lists the arguments in reverse order (pilot 09.12).
			---@diagnostic disable-next-line: param-type-mismatch
			local accepted = entity.set_fluid_filter(index, pair.to)
			if accepted then
				common.record_filter(context)
			else
				common.record_failure(context, pair.from, 0, true)
			end
		end
	end
end

---@param entity LuaEntity
---@param index FluidStorageIndex
---@param fluid Fluid
---@param pair RaziRuntimeMergePair
---@param context RaziRuntimeMergeContext
---@param segmented boolean
local function set_fluid(entity, index, fluid, pair, context, segmented)
	local replacement = {
		name = pair.to,
		amount = fluid.amount,
		temperature = fluid.temperature,
	}
	local moved
	if segmented then
		-- Runtime 2.1.25 expects the index first; the API reference lists the arguments in reverse order (pilot 09.12).
		---@diagnostic disable-next-line: param-type-mismatch
		moved = entity.set_fluid_segment_fluid(index, replacement)
	else
		-- Runtime 2.1.25 expects the index first; the API reference lists the arguments in reverse order (pilot 09.12).
		---@diagnostic disable-next-line: param-type-mismatch
		moved = entity.set_fluid(index, replacement)
	end
	moved = type(moved) == "number" and math.max(0, math.min(moved, fluid.amount)) or 0
	common.record_fluid(context, moved)
	if moved < fluid.amount then
		common.record_failure(context, pair.from, fluid.amount - moved, true)
	end
end

---@param entity LuaEntity
---@param index FluidStorageIndex
---@param context RaziRuntimeMergeContext
local function process_fluid_box(entity, index, context)
	if entity.has_fluid_segment(index) then
		local segment_id = entity.get_fluid_segment_id(index)
		local segment_key = tostring(entity.surface.index) .. ":" .. tostring(segment_id)
		if context.seen_fluid_segments[segment_key] then
			return
		end
		context.seen_fluid_segments[segment_key] = true
		local fluid = entity.get_fluid_segment_fluid(index)
		if not fluid then
			return
		end
		local pair = context.fluid_pairs_by_from[fluid.name]
		if pair and type(fluid.amount) == "number" and fluid.amount > 0 then
			set_fluid(entity, index, fluid, pair, context, true)
		end
		return
	end

	local fluid = entity.get_fluid(index)
	if not fluid then
		return
	end
	local pair = context.fluid_pairs_by_from[fluid.name]
	if pair and type(fluid.amount) == "number" and fluid.amount > 0 then
		set_fluid(entity, index, fluid, pair, context, false)
	end
end

---@param surfaces RaziRuntimeMergeSurfaceEntry[]
---@param context RaziRuntimeMergeContext
function M.process_surfaces(surfaces, context)
	for _, entry in ipairs(surfaces) do
		for _, entity in ipairs(entry.entities) do
			if fluid_storage_count(entity) > 0 then
				process_filters(entity, context)
			end
		end
	end
	for _, entry in ipairs(surfaces) do
		for _, entity in ipairs(entry.entities) do
			if fluid_storage_count(entity) > 0 then
				for index = 1, fluid_storage_count(entity) do
					process_fluid_box(entity, index, context)
				end
			end
		end
	end
end

return M
