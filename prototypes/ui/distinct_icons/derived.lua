local M = {}
local rules = require("prototypes.ui.distinct_icons.rules")

local item_rules = {}
for _, module_name in ipairs({
	"prototypes.ui.distinct_icons.terrapalus",
	"prototypes.ui.distinct_icons.exotic_space_industries",
	"prototypes.ui.distinct_icons.thrusters",
	"prototypes.ui.distinct_icons.skewer_shattered_planet",
}) do
	local module = require(module_name)
	for _, rule in ipairs(module.rules) do
		if rule.type == "item" then
			item_rules[#item_rules + 1] = rule
		end
	end
end

local function shift_components(shift)
	if not shift then
		return 0, 0
	end
	return shift[1] or shift.x or 0, shift[2] or shift.y or 0
end

local function already_composed(recipe, item_icons, source_icon)
	local last_layer = item_icons[#item_icons]
	if not last_layer or not last_layer.icon or last_layer.icon == source_icon then
		return false
	end
	for _, layer in ipairs(recipe.icons) do
		if layer.icon == last_layer.icon then
			return true
		end
	end
	return false
end

local function scaled_layers(source_layers, old_layer)
	local old_size = old_layer.icon_size or 64
	local old_scale = old_layer.scale or 32 / old_size
	local old_shift_x, old_shift_y = shift_components(old_layer.shift)
	local ratio = old_scale / (32 / old_size)
	local layers = {}

	for _, source_layer in ipairs(source_layers) do
		local size = source_layer.icon_size or 64
		local scale = source_layer.scale or 32 / size
		local shift_x, shift_y = shift_components(source_layer.shift)
		local layer = rules.copy_layer(source_layer)
		layer.scale = scale * ratio
		layer.shift = {
			shift_x * ratio + old_shift_x,
			shift_y * ratio + old_shift_y,
		}
		layer.draw_background = old_layer.draw_background
		layers[#layers + 1] = layer
	end

	return layers
end

local function update_recipe(recipe, item_icons, source_icon)
	if already_composed(recipe, item_icons, source_icon) then
		return false
	end

	local icons = {}
	local replaced = false
	for _, layer in ipairs(recipe.icons) do
		if layer.icon == source_icon then
			for _, replacement in ipairs(scaled_layers(item_icons, layer)) do
				icons[#icons + 1] = replacement
			end
			replaced = true
		else
			icons[#icons + 1] = layer
		end
	end

	if replaced then
		recipe.icons = icons
		return true
	end
	return false
end

function M.data_final_fixes()
	local recipes = data.raw.recipe
	if not recipes then
		return
	end

	for _, rule in ipairs(item_rules) do
		local item = data.raw.item and data.raw.item[rule.name]
		if item and item.icons and rules.same(item.icons, rule.icons()) then
			for _, suffix in ipairs({"-recycling", "-macerating"}) do
				local name = rule.name .. suffix
				local recipe = recipes[name]
				if recipe and recipe.icons and update_recipe(recipe, item.icons, rule.source.icon) then
					log("razi-protocol: distinct icons: recipe " .. name .. " = "
						.. serpent.line(recipe.icons, {comment = false}))
				end
			end
		end
	end
end

return M
