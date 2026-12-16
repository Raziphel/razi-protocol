local transitions = {}
---@class TransitionPair
---@field kind string
---@field runtime boolean?
---@field from string
---@field to string
local item_types = {
	"item", "tool", "capsule", "module", "ammo", "item-with-entity-data", "rail-planner", "repair-tool", "gun",
	"armor", "selection-tool",
}

local function find_item(name)
	for _, kind in ipairs(item_types) do
		local prototype = data.raw[kind] and data.raw[kind][name]
		if prototype then
			return prototype
		end
	end
	return nil
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, nested in pairs(value) do
		result[key] = copy(nested)
	end
	return result
end

---@param prototype data.ItemPrototype
---@return data.IconData[]
local function icon_layers(prototype)
	local icons
	if type(prototype.icons) == "table" then
		icons = copy(prototype.icons)
	elseif type(prototype.icon) == "string" then
		icons = {{icon = prototype.icon, icon_size = prototype.icon_size or 64}}
	end
	return icons or {}
end

---@param layer data.IconData
---@return number, number
local function shift(layer)
	local value = layer.shift
	if type(value) ~= "table" then return 0, 0 end
	return value[1] or value.x or 0, value[2] or value.y or 0
end

---@param prototype data.ItemPrototype
---@param scale number
---@param offset number[]
---@return data.IconData[]
local function placed_layers(prototype, scale, offset)
	local icons = icon_layers(prototype)
	local first = icons[1]
	if not first then return icons end
	local first_size = first.icon_size or prototype.icon_size or 64
	local first_scale = first.scale or 32 / first_size
	local ratio = scale * 64 / (first_scale * first_size)
	for _, layer in ipairs(icons) do
		local size = layer.icon_size or prototype.icon_size or first_size
		local layer_scale = layer.scale or 32 / size
		local x, y = shift(layer)
		layer.icon_size = size
		layer.scale = layer_scale * ratio
		layer.shift = {x * ratio + offset[1], y * ratio + offset[2]}
	end
	return icons
end

---@param source data.ItemPrototype
---@param target data.ItemPrototype
---@param source_name string
---@param target_name string
---@return data.IconData[]
local function target_icons(source, target, source_name, target_name)
	local icons = placed_layers(source, 0.28125, {-6, -6})
	local target_layers = placed_layers(target, 0.34375, {4, 4})
	if #icons == 0 or #target_layers == 0 then
		error("Missing icon layers for conversion from " .. source_name .. " to " .. target_name)
	end
	for _, layer in ipairs(target_layers) do
		icons[#icons + 1] = layer
	end
	return icons
end

local function recipe_name(from)
	return "razi-convert-" .. from:gsub("_", "-")
end

---@param pair TransitionPair
---@param source data.ItemPrototype
---@param target data.ItemPrototype
---@return data.RecipePrototype
local function make_recipe(pair, source, target)
	local name = recipe_name(pair.from)
	return {
		type = "recipe",
		name = name,
		icons = target_icons(source, target, pair.from, pair.to),
		subgroup = target.subgroup,
		order = (target.order or "") .. "-z[razi-convert]",
		localised_name = {"recipe-name." .. name},
		localised_description = {"recipe-description.razi-convert-shared-item"},
		ingredients = {{type = "item", name = pair.from, amount = 1}},
		results = {{type = "item", name = pair.to, amount = 1}},
		main_product = pair.to,
		categories = {"crafting"},
		energy_required = 0.5,
		enabled = true,
		allow_productivity = false,
		maximum_productivity = 0,
		allow_quality = false,
		auto_recycle = false,
		allow_as_intermediate = false,
		unlock_results = false,
		hide_from_player_crafting = false,
	}
end

---@param active TransitionPair[]
function transitions.data_final_fixes(active)
	local recipes = {}
	for _, pair in ipairs(active) do
		if pair.kind == "items" and pair.runtime then
			local source = find_item(pair.from)
			if not source then
				error("Missing transition source item " .. pair.from)
			end
			local target = find_item(pair.to)
			if not target then
				error("Missing transition target item " .. pair.to .. " for " .. pair.from)
			end
			local prototype = make_recipe(pair, source, target)
			recipes[#recipes + 1] = prototype
			log("razi-protocol: added transition recipe " .. prototype.name .. " (" .. pair.from .. " -> " .. pair.to .. ")")
		end
	end
	if #recipes > 0 then
		data:extend(recipes)
	end
end

return transitions
