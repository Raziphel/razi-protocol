local M = {}
local rules = require("prototypes.ui.distinct_icons.rules")

---@param records DistinctIconRecord[]
---@param proto_type string
---@param name string
---@param why string
---@param from DistinctIconSource?
---@param to DistinctIconLayer[]
function M.add_record(records, proto_type, name, why, from, to)
	local record = {type = proto_type, name = name, why = why, to = to}
	if from then record.from = from end
	records[#records + 1] = record
end

---@param path string
---@param size number
---@param scale number?
---@param shift number[]?
---@param tint table?
---@return DistinctIconLayer
function M.icon_layer(path, size, scale, shift, tint)
	local layer = {icon = path, icon_size = size}
	if scale then layer.scale = scale end
	if shift then layer.shift = shift end
	if tint then layer.tint = tint end
	return layer
end

---@param records DistinctIconRecord[]
---@param name string
---@param entity_type string
---@param from_path string
---@param to DistinctIconLayer[]
---@param why string
---@param item_size number?
function M.add_item_and_entity(records, name, entity_type, from_path, to, why, item_size)
	local from = {icon = from_path, icon_size = item_size or 64}
	M.add_record(records, "item", name, why, from, to)
	M.add_record(records, entity_type, name, why, from, to)
end

M.stage_badges = {
	[2] = "__base__/graphics/icons/signal/signal_2.png",
	[3] = "__base__/graphics/icons/signal/signal_3.png",
}

---@param record DistinctIconRecord
---@param alternatives table<string, DistinctIconSource>?
---@return string?
local function missing_icon_mod(record, alternatives)
	---@param path string?
	---@return string?
	local function missing_mod(path)
		local mod_name = path and path:match("^__([^/]+)__/")
		if mod_name and mod_name ~= "core" and (not mods or mods[mod_name] == nil) then
			return mod_name
		end
	end

	for _, layer in ipairs(record.to) do
		local mod_name = missing_mod(layer.icon)
		if mod_name then return mod_name end
	end

	local alternative = alternatives and alternatives[record.type .. "/" .. record.name]
	if alternative then
		local mod_name = missing_mod(alternative.icon)
		if mod_name then return mod_name end
		for _, layer in ipairs(alternative.icons or {}) do
			mod_name = missing_mod(layer.icon)
			if mod_name then return mod_name end
		end
	end
end

---@param records DistinctIconRecord[]
---@param alternatives table<string, DistinctIconSource>?
function M.apply(records, alternatives)
	local applied, skipped = 0, 0
	for _, record in ipairs(records) do
		local prototypes = data.raw[record.type]
		local prototype = prototypes and prototypes[record.name]
		local matches = false
		local missing_mod = prototype and missing_icon_mod(record, alternatives)
		if prototype and not missing_mod then
			local current = {icon = prototype.icon, icon_size = prototype.icon_size, icons = prototype.icons}
			local expected_size = record.type == "technology" and 256 or 64
			if record.from == nil then
				matches = prototype.icon == nil and prototype.icons == nil
			else
				matches = rules.same_icons(current, record.from, expected_size)
			end
			if not matches and alternatives then
				matches = rules.same_icons(current, alternatives[record.type .. "/" .. record.name], expected_size)
			end
		end
		if missing_mod then
			skipped = skipped + 1
			log("razi-protocol: distinct icon skipped " .. record.type .. " " .. record.name .. ": needs mod " .. missing_mod)
		elseif matches then
			local icons = {}
			for _, layer in ipairs(record.to) do icons[#icons + 1] = rules.copy_layer(layer) end
			prototype.icons = icons
			prototype.icon = nil
			prototype.icon_size = nil
			applied = applied + 1
			log("razi: final icon " .. record.type .. " " .. record.name .. " changed")
		else
			skipped = skipped + 1
			log("razi-protocol: final icons skipped " .. record.type .. " " .. record.name .. (prototype and ": icon changed" or ": prototype missing"))
		end
	end
	log("razi-protocol: final icons applied " .. applied .. ", skipped " .. skipped)
end

return M
