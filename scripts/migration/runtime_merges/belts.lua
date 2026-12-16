local common = require("scripts.migration.runtime_merges.common")

local M = {}

---@type defines.transport_line[]?
local transport_line_ids

---@param maximum defines.transport_line
---@return defines.transport_line[]
local function lines_through(maximum)
	if not transport_line_ids then
		transport_line_ids = {}
		local seen = {}
		for _, line_index in pairs(defines.transport_line) do
			if line_index > 0 and not seen[line_index] then
				seen[line_index] = true
				transport_line_ids[#transport_line_ids + 1] = line_index
			end
		end
		table.sort(transport_line_ids)
	end
	local result = {}
	for _, line_index in ipairs(transport_line_ids) do
		if line_index <= maximum then
			result[#result + 1] = line_index
		end
	end
	return result
end

local belt_types = {
	["transport-belt"] = true,
	["underground-belt"] = true,
	["splitter"] = true,
	["lane-splitter"] = true,
	loader = true,
	["loader-1x1"] = true,
	["linked-belt"] = true,
}

---@param entities LuaEntity[]
---@param context RaziRuntimeMergeContext
function M.process_entities(entities, context)
	for _, entity in ipairs(entities) do
		if belt_types[entity.type] then
			local maximum = entity.get_max_transport_line_index()
			for _, transport_line_index in ipairs(lines_through(maximum)) do
				local line = entity.get_transport_line(transport_line_index)
				local has_source = false
				for _, pair in ipairs(context.item_pairs) do
					if line.get_item_count({name = pair.from}) > 0 then
						has_source = true
						break
					end
				end
				if has_source then
					for _, entry in ipairs(line.get_detailed_contents()) do
						local pair = context.item_pairs_by_from[entry.stack.name]
						if pair then
							common.try_stack(entry.stack, pair, context)
						end
					end
				end
			end
		end
	end
end

return M
