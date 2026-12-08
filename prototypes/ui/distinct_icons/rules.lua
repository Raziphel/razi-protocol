local rules = {}

function rules.same(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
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
