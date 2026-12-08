local common = require("scripts.migration.crushed_coal_merge.common")

local M = {}

local belt_types = {
	["transport-belt"] = true,
	["underground-belt"] = true,
	["splitter"] = true,
	["lane-splitter"] = true,
	loader = true,
	["loader-1x1"] = true,
	["linked-belt"] = true,
}

function M.process_entities(entities, context)
	for _, entity in ipairs(entities) do
		if belt_types[entity.type] then
			local maximum = entity.get_max_transport_line_index()
			for line_index = 1, maximum do
				local line = entity.get_transport_line(line_index)
				local has_source = false
				for _, pair in ipairs(context.pairs) do
					if line.get_item_count({name = pair.from}) > 0 then
						has_source = true
						break
					end
				end
				if has_source then
					for _, entry in ipairs(line.get_detailed_contents()) do
						local pair = context.pairs_by_from[entry.stack.name]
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
