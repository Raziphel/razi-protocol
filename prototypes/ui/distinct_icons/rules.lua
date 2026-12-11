local rules = {}

function rules.same(left, right)
	-- Factorio serializes colors as either positional arrays or named fields.
	-- Compare their channel values rather than the table representation.
	local function color_table(value)
		return type(value) == "table" and (value.r ~= nil or value.g ~= nil or value.b ~= nil or value.a ~= nil
			or (type(value[1]) == "number" and type(value[2]) == "number" and type(value[3]) == "number"
				and (value[4] == nil or type(value[4]) == "number") and value[5] == nil))
	end
	if color_table(left) and color_table(right) then
		local function channel(color, name, index)
			return color[name] ~= nil and color[name] or color[index]
		end
		for index, name in ipairs({"r", "g", "b", "a"}) do
			local left_channel, right_channel = channel(left, name, index), channel(right, name, index)
			if index == 4 then
				left_channel, right_channel = left_channel or 1, right_channel or 1
			end
			if type(left_channel) == "number" and type(right_channel) == "number" then
				if math.abs(left_channel - right_channel) > 0.000001 then return false end
			elseif left_channel ~= right_channel then
				return false
			end
		end
		return true
	end
	if type(left) ~= type(right) then return false end
	if type(left) == "number" then return math.abs(left - right) <= 0.000001 end
	if type(left) ~= "table" then return left == right end
	for key, value in pairs(left) do
		if not rules.same(value, right[key]) then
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

local function channels(color)
	if type(color) ~= "table" then return {1, 1, 1, 1} end
	return {
		color.r or color[1] or 1,
		color.g or color[2] or 1,
		color.b or color[3] or 1,
		color.a or color[4] or 1,
	}
end

local function layers(value)
	if type(value) ~= "table" then return nil end
	if value.icons then return value.icons end
	if value.icon then return {{icon = value.icon, icon_size = value.icon_size, scale = value.scale,
		shift = value.shift, tint = value.tint, floating = value.floating}} end
	return value
end

local function normalized_layer(layer, expected_size)
	local size = layer.icon_size or 64
	local shift = layer.shift or {0, 0}
	return {
		icon = layer.icon,
		icon_size = size,
		scale = layer.scale or (expected_size / 2) / size,
		shift = {shift[1] or shift.x or 0, shift[2] or shift.y or 0},
		tint = channels(layer.tint),
		floating = layer.floating or false,
	}
end

function rules.same_icons(left, right, expected_size)
	expected_size = expected_size or 64
	local left_layers, right_layers = layers(left), layers(right)
	if not left_layers or not right_layers or #left_layers ~= #right_layers then return false end
	for index = 1, #left_layers do
		if not rules.same(normalized_layer(left_layers[index], expected_size), normalized_layer(right_layers[index], expected_size)) then
			return false
		end
	end
	return true
end

function rules.same_icon_layer(left, right, expected_size, ignore_placement)
	if not left or not right then return false end
	local a, b = normalized_layer(left, expected_size or 64), normalized_layer(right, expected_size or 64)
	if ignore_placement then a.scale, b.scale, a.shift, b.shift = nil, nil, nil, nil end
	return rules.same(a, b)
end

function rules.copy_layer(source)
	local layer = {}
	for key, value in pairs(source) do
		if key == "tint" or key == "shift" then
			local copy = {}
			for index, component in pairs(value) do
				copy[index] = component
			end
			layer[key] = copy
		else
			layer[key] = value
		end
	end
	return layer
end

local function apply_rule(rule)
	local prototypes = data.raw[rule.type]
	local prototype = prototypes and prototypes[rule.name]
	if not prototype then
		return
	end

	local icons = rule.icons()
	if prototype.icon == nil and rules.same(prototype.icons, icons) then
		return
	end

	local matches_size = rule.source.icon_size == nil
		and (prototype.icon_size == nil or prototype.icon_size == 64)
		or prototype.icon_size == rule.source.icon_size
	if prototype.icon == rule.source.icon and prototype.icons == nil and matches_size then
		prototype.icons = icons
		prototype.icon = nil
		prototype.icon_size = nil
		log("razi-protocol: distinct icons: " .. rule.type .. " " .. rule.name .. " = "
			.. serpent.line(icons, {comment = false}))
		return
	end

	log("razi-protocol: distinct icons: skipped " .. rule.type .. " " .. rule.name .. ": icon changed")
end

function rules.apply(list)
	for _, rule in ipairs(list) do
		if mods[rule.mod] then
			apply_rule(rule)
		end
	end
end

return rules
