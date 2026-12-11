local M = {}

local ITEM_ICON = "__razi-protocol__/graphics/icons/distinct/silica-crusher-icon.png"
local ITEM_ICON_SIZE = 64
local OLD_ENTITY = "__Nexus-Graphics__/graphics/entity/advanced-crusher.png"
local OLD_ANIMATION = "__Nexus-Graphics__/graphics/entity/advanced-crusher-animation.png"
local NEW_ENTITY = "__razi-protocol__/graphics/entity/distinct/silica-crusher.png"
local NEW_ANIMATION = "__razi-protocol__/graphics/entity/distinct/silica-crusher-animation.png"
local SAND_ICON = "__Nexus-Graphics__/graphics/items/silica-rich-sand.png"

local NAMES = {"advanced-crusher", "bioluminescent-advanced-crusher", "harene-infused-advanced-crusher"}

local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, nested in pairs(value) do result[key] = copy(nested) end
	return result
end

local function layers_of(prototype)
	if prototype.icons then return copy(prototype.icons) end
	if prototype.icon then return {{icon = prototype.icon, icon_size = prototype.icon_size or ITEM_ICON_SIZE}} end
	return {}
end

local function set_icon(prototype, sand_icon)
	if not prototype then return end
	local extra_layers = {}
	for _, layer in ipairs(layers_of(prototype)) do
		if layer.icon ~= "__Nexus-Graphics__/graphics/items/advanced-crusher.png"
			and layer.icon ~= ITEM_ICON and layer.icon ~= sand_icon then
			extra_layers[#extra_layers + 1] = layer
		end
	end
	local icons = {
		{icon = ITEM_ICON, icon_size = ITEM_ICON_SIZE},
		{icon = sand_icon, icon_size = 64, scale = 0.28125, shift = {9, -9}},
	}
	for _, layer in ipairs(extra_layers) do icons[#icons + 1] = layer end
	prototype.icons = icons
	prototype.icon = nil
	prototype.icon_size = nil
end

local function replace_graphics(value)
	if type(value) ~= "table" then return end
	for key, nested in pairs(value) do
		if key == "filename" and nested == OLD_ENTITY then
			value[key] = NEW_ENTITY
		elseif key == "filename" and nested == OLD_ANIMATION then
			value[key] = NEW_ANIMATION
		elseif type(nested) == "table" then
			replace_graphics(nested)
		end
	end
end

function M.data_final_fixes()
	local raw = data and data.raw or {}
	local items = raw.item or {}
	local sand = items["silica-rich-sand"]
	if not sand then return end
	local sand_icon = sand.icon or (sand.icons and sand.icons[1] and sand.icons[1].icon) or SAND_ICON
	for _, name in ipairs(NAMES) do
		set_icon(items[name], sand_icon)
		set_icon((raw.recipe or {})[name], sand_icon)
		local entity = (raw["assembling-machine"] or {})[name]
		if entity then
			set_icon(entity, sand_icon)
			replace_graphics(entity.graphics_set)
		end
	end
end

return M
