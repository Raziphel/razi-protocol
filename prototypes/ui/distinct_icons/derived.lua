local M = {}
local rules = require("prototypes.ui.distinct_icons.rules")
local final_icons = require("prototypes.ui.distinct_icons.final_icons")
local queue_icons = require("prototypes.ui.distinct_icons.queue_icons.init")
local keep_icons = require("prototypes.ui.distinct_icons.keep_icons")
local legacy_modules = {
	"prototypes.ui.distinct_icons.terrapalus",
	"prototypes.ui.distinct_icons.exotic_space_industries",
	"prototypes.ui.distinct_icons.thrusters",
	"prototypes.ui.distinct_icons.skewer_shattered_planet",
}

local item_prototype_types = {
	item = true,
	module = true,
	ammo = true,
	armor = true,
	capsule = true,
	gun = true,
	tool = true,
	["selection-tool"] = true,
	["rail-planner"] = true,
	["item-with-entity-data"] = true,
	["item-with-tags"] = true,
	["item-with-label"] = true,
	["item-with-inventory"] = true,
	["item-with-fluid"] = true,
	blueprint = true,
	["blueprint-book"] = true,
	["copy-paste-tool"] = true,
	["deconstruction-item"] = true,
	["upgrade-item"] = true,
	["spidertron-remote"] = true,
	["space-platform-starter-pack"] = true,
}

local review_family_prefixes = {
	"bioluminescent-", "harene-infused-", "overclocked-", "halo-charged-", "mis-insert-", "yeet-",
	"void-data-disk-", "void-disk-", "void-synthesis-", "upcycling-", "kr-matter-to-",
	"maraxsis-fluid-void-", "kr-burn-", "s6xvc-", "s6xvcinv-", "umr_interface_",
}

---@param value table?
---@return number, number
local function shifts(value)
	if not value then return 0, 0 end
	return value[1] or value.x or 0, value[2] or value.y or 0
end

---@param record table
---@return table[]?
local function record_layers(record)
	if record.to then return record.to end
	if record.icons then return record.icons() end
	return nil
end

---@param record table
---@return table[]?
local function from_layers(record)
	local from = record.from or record.source
	if not from then return nil end
	if from.icons then return from.icons end
	if from.icon then return {{icon = from.icon, icon_size = from.icon_size}} end
	return nil
end

---@param proto_type string
---@return boolean
local function is_item_source_type(proto_type)
	return proto_type == "fluid" or item_prototype_types[proto_type] == true
end

---@param sources table[]
---@param seen table
---@param record table
---@param froms table[][]
local function add_source(sources, seen, record, froms)
	local key = record.type .. "\0" .. record.name
	local to = record_layers(record)
	if not seen[key] and #froms > 0 and to and #to > 0 then
		seen[key] = true
		sources[#sources + 1] = {
			type = record.type,
			name = record.name,
			froms = froms,
			to = to,
		}
	end
end

---@param left table
---@param right table
---@return boolean
local function source_before(left, right)
	if #left.name ~= #right.name then return #left.name > #right.name end
	if left.name ~= right.name then return left.name < right.name end
	return left.type < right.type
end

---@return table[]
local function get_sources()
	local sources, seen = {}, {}
	local alternatives = require("prototypes.ui.distinct_icons.final_icons_alt")
	for _, record in ipairs(final_icons.records) do
		if is_item_source_type(record.type) then
			local froms = {}
			local from = from_layers(record)
			if from then froms[#froms + 1] = from end
			local alternate = alternatives[record.type .. "/" .. record.name]
			if alternate then froms[#froms + 1] = from_layers({from = alternate}) end
			add_source(sources, seen, record, froms)
		end
	end
	for _, record in ipairs(queue_icons) do
		if is_item_source_type(record.type) then
			local from = from_layers(record)
			add_source(sources, seen, record, from and {from} or {})
		end
	end
	for _, module_name in ipairs(legacy_modules) do
		local module = require(module_name)
		for _, record in ipairs(module.rules) do
			if is_item_source_type(record.type) then
				local from = from_layers(record)
				add_source(sources, seen, record, from and {from} or {})
			end
		end
	end
	table.sort(sources, source_before)
	return sources
end

---@param name string
---@param proto_type string
---@return string[]
local function derived_names(name, proto_type)
	local names = {name .. "-recycling", name .. "-macerating", "fu_burn_" .. name .. "_recipe",
		"kr-crush-" .. name, "item-" .. name .. "-panglia_crushing", "yeet-item-" .. name,
		"usnr_aperture_control_" .. name, name .. "-arcane-infusion-normal"}
	if proto_type == "fluid" then
		for _, suffix in ipairs({
			"-barrel", "-barrel-recycling", "-barrel-macerating", "-barrel-fluid-recovery", "-flaring",
		}) do
			names[#names + 1] = name .. suffix
		end
		names[#names + 1] = "empty-" .. name .. "-barrel"
		names[#names + 1] = "kr-burn-" .. name
		names[#names + 1] = "maraxsis-fluid-void-" .. name
		names[#names + 1] = "fu_burn_" .. name .. "-barrel_recipe"
		names[#names + 1] = "item-" .. name .. "-barrel-panglia_crushing"
		names[#names + 1] = "yeet-item-" .. name .. "-barrel"
	end
	return names
end

---@param source table
---@return table<string, boolean>
local function known_derived_names(source)
	local names = {}
	local families = {source.name}
	for _, prefix in ipairs(review_family_prefixes) do
		families[#families + 1] = prefix .. source.name
	end
	for _, family in ipairs(families) do
		for _, name in ipairs(derived_names(family, source.type)) do names[name] = true end
	end
	if source.type == "fluid" then
		names["fill-" .. source.name .. "-barrel"] = true
		names["empty-" .. source.name .. "-barrel"] = true
	end
	return names
end

---@param candidate string
---@param source string
---@return boolean
local function contains_name_segment(candidate, source)
	local position = 1
	while true do
		local first, last = candidate:find(source, position, true)
		if not first or not last then return false end
		local before = first == 1 or candidate:sub(first - 1, first - 1) == "-" or candidate:sub(first - 1, first - 1) == "_"
		local after = last == #candidate or candidate:sub(last + 1, last + 1) == "-" or candidate:sub(last + 1, last + 1) == "_"
		if before and after then return true end
		position = first + 1
	end
end

---@param candidate string
---@param source table
---@param known_names table<string, boolean>
---@return boolean
local function allowed_candidate_name(candidate, source, known_names)
	if candidate == source.name or known_names[candidate] then return true end
	for _, prefix in ipairs(review_family_prefixes) do
		if candidate:sub(1, #prefix) == prefix
			and contains_name_segment(candidate:sub(#prefix + 1), source.name) then
			return true
		end
	end
	return false
end

---@param prototype table
---@return table[]?
local function prototype_layers(prototype)
	if prototype.icons then return prototype.icons end
	if prototype.icon then
		return {{icon = prototype.icon, icon_size = prototype.icon_size, scale = prototype.scale,
			shift = prototype.shift, tint = prototype.tint, floating = prototype.floating,
			draw_background = prototype.draw_background}}
	end
	return nil
end

---@return table<string, table[]>
local function index_candidates()
	local index = {}
	for proto_type, prototypes in pairs(data.raw) do
		if proto_type ~= "technology" and type(prototypes) == "table" then
			for name, prototype in pairs(prototypes) do
				if type(prototype) == "table" then
					local layers = prototype_layers(prototype)
					local indexed_icons = {}
					for _, layer in ipairs(layers or {}) do
						if type(layer.icon) == "string" and not indexed_icons[layer.icon] then
							indexed_icons[layer.icon] = true
							index[layer.icon] = index[layer.icon] or {}
							index[layer.icon][#index[layer.icon] + 1] = {
								type = proto_type,
								name = name,
								prototype = prototype,
							}
						end
					end
				end
			end
		end
	end
	return index
end

---@param layers table[]
---@param from table[]
---@param expected_size number
---@return integer?
local function source_layer_start(layers, from, expected_size)
	if #from == 0 or #layers < #from then return nil end
	for start = 1, #layers - #from + 1 do
		local matches = true
		for offset, old_layer in ipairs(from) do
			if not rules.same_icon_layer(layers[start + offset - 1], old_layer, expected_size, true) then
				matches = false
				break
			end
		end
		if matches then return start end
	end
	return nil
end

---@param source_layers table[]
---@param old_layer table
---@return table[]
local function scaled_layers(source_layers, old_layer)
	local old_size = old_layer.icon_size or 64
	local old_scale = old_layer.scale or 32 / old_size
	local ox, oy = shifts(old_layer.shift)
	local ratio = old_scale / (32 / old_size)
	local result = {}
	for _, source in ipairs(source_layers) do
		local layer = rules.copy_layer(source)
		local size = source.icon_size or 64
		local scale = source.scale or 32 / size
		local sx, sy = shifts(source.shift)
		layer.scale = scale * ratio
		layer.shift = {sx * ratio + ox, sy * ratio + oy}
		if old_layer.tint ~= nil and layer.tint == nil then
			layer.tint = rules.copy_layer({tint = old_layer.tint}).tint
		end
		if old_layer.draw_background ~= nil then layer.draw_background = old_layer.draw_background end
		result[#result + 1] = layer
	end
	return result
end

---@param layers table[]
---@param to table[]
---@param expected_size number
---@return boolean
local function already_has_to(layers, to, expected_size)
	if #to == 0 then return false end
	for start, base in ipairs(layers) do
		if rules.same_icon_layer(base, to[1], expected_size, true) then
			local expected_layers = scaled_layers(to, base)
			if start + #expected_layers - 1 <= #layers then
				local matches = true
				for offset, expected in ipairs(expected_layers) do
					if not rules.same_icon_layer(layers[start + offset - 1], expected, expected_size) then
						matches = false
						break
					end
				end
				if matches then return true end
			end
		end
	end
	return false
end

---@param derived table
---@param from_options table[][]
---@param to table[]
---@param expected_size number
---@return string, string?
local function replace_source(derived, from_options, to, expected_size)
	local input_icons = prototype_layers(derived)
	if not input_icons then return "skipped", "no icon or icons array" end
	if already_has_to(input_icons, to, expected_size) then return "already", nil end
	local start, from
	for _, option in ipairs(from_options) do
		start = source_layer_start(input_icons, option, expected_size)
		if start then
			from = option
			break
		end
	end
	if not start or not from then return "skipped", "source block from/from-alt not found" end
	local old_layer = input_icons[start]
	if not old_layer then return "skipped", "source layer is missing" end
	local replacement = scaled_layers(to, old_layer)
	local replacement_icons = {}
	for index, layer in ipairs(input_icons) do
		if index == start then
			for _, new_layer in ipairs(replacement) do replacement_icons[#replacement_icons + 1] = new_layer end
		end
		if index < start or index >= start + #from then replacement_icons[#replacement_icons + 1] = layer end
	end
	derived.icons = replacement_icons
	derived.icon, derived.icon_size = nil, nil
	return "changed", nil
end

---@return table<string, boolean>
local function table_owned_prototypes()
	local owned = {}
	for _, records in ipairs({final_icons.records, queue_icons}) do
		for _, record in ipairs(records) do
			local key = record.type .. "\0" .. record.name
			owned[key] = true
		end
	end
	return owned
end

---@param source table
---@param index table<string, table[]>
---@return table[]
local function source_candidates(source, index)
	local candidates, seen = {}, {}
	for _, from in ipairs(source.froms) do
		local first = from[1]
		for _, candidate in ipairs(first and index[first.icon] or {}) do
			local key = candidate.type .. "\0" .. candidate.name
			if not seen[key] then
				seen[key] = true
				candidates[#candidates + 1] = candidate
			end
		end
	end
	return candidates
end

---@param sources table[]
---@param index table<string, table[]>
---@return table<string, table>
local function most_specific_sources(sources, index)
	local candidates, seen = {}, {}
	for _, source in ipairs(sources) do
		for _, candidate in ipairs(source_candidates(source, index)) do
			local key = candidate.type .. "\0" .. candidate.name
			if not seen[key] then
				seen[key] = true
				candidates[#candidates + 1] = candidate
			end
		end
	end

	local owners = {}
	for _, candidate in ipairs(candidates) do
		for _, source in ipairs(sources) do
			if contains_name_segment(candidate.name, source.name) then
				owners[candidate.type .. "\0" .. candidate.name] = source
				break
			end
		end
	end
	return owners
end

---@return integer
function M.data_final_fixes()
	local applied, already, skipped = 0, 0, 0
	local sources = get_sources()
	local index = index_candidates()
	local owners = most_specific_sources(sources, index)
	local owned = table_owned_prototypes()
	local kept = {}
	for _, record in ipairs(keep_icons) do
		kept[record.type .. "\0" .. record.name] = true
	end
	local processed = {}
	for _, source in ipairs(sources) do
		local prototypes = data.raw[source.type]
		local prototype = prototypes and prototypes[source.name]
		if prototype and rules.same_icons(prototype, source.to, 64) then
			local source_layers = {}
			for _, layer in ipairs(source.to) do source_layers[#source_layers + 1] = rules.copy_layer(layer) end
			local known_names = known_derived_names(source)
			for _, candidate in ipairs(source_candidates(source, index)) do
				local key = candidate.type .. "\0" .. candidate.name
				if owners[key] == source and not owned[key] and not kept[key] and not processed[key]
					and contains_name_segment(candidate.name, source.name) then
					local layers = prototype_layers(candidate.prototype) or {}
					local matched_from
					for _, from in ipairs(source.froms) do
						if source_layer_start(layers, from, 64) then
							matched_from = from
							break
						end
					end
					if matched_from then
						if not allowed_candidate_name(candidate.name, source, known_names) then
							skipped = skipped + 1
							log("razi-protocol: derived candidate skipped " .. candidate.type .. " " .. candidate.name
								.. " for " .. source.type .. " " .. source.name)
						else
							local result, reason = replace_source(candidate.prototype, source.froms, source_layers, 64)
							if result == "changed" then
								applied = applied + 1
								processed[key] = true
								log("razi-protocol: derived icon " .. candidate.type .. " " .. candidate.name .. " changed")
							elseif result == "already" then
								already = already + 1
								processed[key] = true
							else
								skipped = skipped + 1
								log("razi-protocol: derived candidate skipped " .. candidate.type .. " " .. candidate.name
									.. " for " .. source.type .. " " .. source.name .. ": " .. tostring(reason))
							end
						end
					end
				end
			end
		end
	end
	log("razi-protocol: derived icons rebuilt " .. applied .. ", already " .. already .. ", skipped " .. skipped)
	return applied
end

return M
