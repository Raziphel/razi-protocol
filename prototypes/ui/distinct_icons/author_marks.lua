local M = {}

local rules = require("prototypes.ui.distinct_icons.rules")
local final_icons = require("prototypes.ui.distinct_icons.final_icons")
local queue_icons = require("prototypes.ui.distinct_icons.queue_icons.init")

local foliax_mark = "__razi-protocol__/graphics/icons/distinct/foliax-mark.png"
local obsidiax_mark = "__razi-protocol__/graphics/icons/distinct/obsidiax-mark.png"

local explicit_targets = {
	["aai-foliax-loader"] = "foliax",
	["foliax-space-science-pack"] = "foliax",
	["sulfur-bacteria-basic"] = "obsidiax",
	["sulfur-bacteria-mid"] = "obsidiax",
	["sulfur-bacteria-advanced"] = "obsidiax",
}

---@param records table[]
---@param owned table<string, boolean>
local function add_owned_recipes(records, owned)
	for _, record in ipairs(records) do
		if record.type == "recipe" then
			owned[record.name] = true
		end
	end
end

local owned_recipes = {}
add_owned_recipes(final_icons.records, owned_recipes)
add_owned_recipes(queue_icons, owned_recipes)

---@param value string
---@param prefix string
---@return boolean
local function starts_with(value, prefix)
	return value:sub(1, #prefix) == prefix
end

---@param value string
---@param suffix string
---@return boolean
local function ends_with(value, suffix)
	return value:sub(-#suffix) == suffix
end

---@param name string
---@return string?
local function target_kind(name)
	if explicit_targets[name] then
		return explicit_targets[name]
	end
	if starts_with(name, "foliax-") then
		return "foliax"
	end
	if starts_with(name, "obsidiax-") then
		return "obsidiax"
	end
	return nil
end

---@param output table
---@return string?
local function output_name(output)
	return output.name or output[1]
end

---@param output table
---@return string
local function output_type(output)
	return output.type or "item"
end

---@param recipe table
---@return table[]
local function recipe_outputs(recipe)
	if type(recipe.results) == "table" and #recipe.results > 0 then
		return recipe.results
	end
	if recipe.result then
		return {{name = recipe.result, type = recipe.result_type or "item"}}
	end
	return {}
end

---@param entry table
---@return table?
local function product_prototype(entry)
	local name = output_name(entry)
	if not name then
		return nil
	end
	local candidates = {}
	if output_type(entry) == "fluid" then
		candidates = {"fluid"}
	elseif output_type(entry) == "item" then
		candidates = {"item", "module", "tool", "ammo", "armor", "capsule", "gun", "selection-tool",
			"rail-planner", "item-with-entity-data", "item-with-tags", "item-with-label", "item-with-inventory",
			"blueprint", "blueprint-book", "deconstruction-item", "upgrade-item", "spidertron-remote",
			"copy-paste-tool", "space-platform-starter-pack"}
	end
	for _, prototype_type in ipairs(candidates) do
		local prototype = data.raw[prototype_type] and data.raw[prototype_type][name]
		if prototype then
			return prototype
		end
	end
	for prototype_type, prototypes in pairs(data.raw) do
		if prototype_type ~= "recipe" and prototype_type ~= "technology" and type(prototypes) == "table" then
			local prototype = prototypes[name]
			if prototype then
				return prototype
			end
		end
	end
	return nil
end

---@param prototype table
---@return table[]?
local function icon_layers(prototype)
	if type(prototype.icons) == "table" and #prototype.icons > 0 then
		local copied = {}
		for _, layer in ipairs(prototype.icons) do
			copied[#copied + 1] = rules.copy_layer(layer)
		end
		return copied
	end
	if prototype.icon then
		return {rules.copy_layer({
			icon = prototype.icon,
			icon_size = prototype.icon_size,
			scale = prototype.scale,
			shift = prototype.shift,
			tint = prototype.tint,
			floating = prototype.floating,
			draw_background = prototype.draw_background,
		})}
	end
	return nil
end

---@param left table[]
---@param right table[]
---@return boolean
local function rules_same_art(left, right)
	if #left ~= #right then
		return false
	end
	for index, layer in ipairs(left) do
		if type(layer.icon) ~= "string" or layer.icon ~= right[index].icon then
			return false
		end
	end
	return true
end

---@param recipe table
---@param outputs table[]
---@return table?
local function main_product_entry(recipe, outputs)
	if recipe.main_product then
		for _, output in ipairs(outputs) do
			if output_name(output) == recipe.main_product then
				return output
			end
		end
		return {name = recipe.main_product}
	end
	if #outputs == 1 then
		return outputs[1]
	end
	local recipe_icons = icon_layers(recipe)
	if not recipe_icons then
		return nil
	end
	for _, output in ipairs(outputs) do
		local prototype = product_prototype(output)
		local product_icons = prototype and icon_layers(prototype) or nil
		if product_icons and rules_same_art(recipe_icons, product_icons) then
			return output
		end
	end
	return nil
end

---@param recipes table<string, table>
---@return table<string, table[]>
local function producers_by_product(recipes)
	local index = {}
	for name, recipe in pairs(recipes) do
		for _, output in ipairs(recipe_outputs(recipe)) do
			local product_name = output_name(output)
			if product_name then
				local key = output_type(output) .. "\0" .. product_name
				index[key] = index[key] or {}
				index[key][#index[key] + 1] = {name = name, recipe = recipe, output = output}
			end
		end
	end
	return index
end

---@param name string
---@return boolean
local function excluded_recipe_name(name)
	return ends_with(name, "-recycling") or ends_with(name, "-arcane-infusion-normal")
		or ends_with(name, "-fluid-recovery") or ends_with(name, "-refresh-freshness")
		or (starts_with(name, "empty-") and ends_with(name, "-barrel"))
		or starts_with(name, "void-synthesis-") or starts_with(name, "usnr_aperture_control_")
		or starts_with(name, "scrap-recycling-")
end

---@param name string
---@param kind string
---@return boolean
local function belongs_to_target_family(name, kind)
	if kind == "foliax" then
		return starts_with(name, "foliax-")
	end
	return starts_with(name, "obsidiax-") or starts_with(name, "sulfur-bacteria-")
end

---@param output table
---@return boolean
local function guaranteed_output(output)
	if (output.probability or 1) < 1 or (output.independent_probability or 1) < 1 then
		return false
	end
	local shared_probability = output.shared_probability
	local lower_bound = 1
	if type(shared_probability) == "table" then
		lower_bound = shared_probability.min or 0
	elseif shared_probability ~= nil then
		lower_bound = shared_probability
	end
	return lower_bound >= 1
end

---@param name string
---@param output table
---@param kind string
---@param product_index table<string, table[]>
---@return boolean
local function has_other_guaranteed_recipe(name, output, kind, product_index)
	local product_name = output_name(output)
	if not product_name then
		return false
	end
	local key = output_type(output) .. "\0" .. product_name
	for _, producer in ipairs(product_index[key] or {}) do
		local other_recipe = producer.recipe
		if producer.name ~= name and not other_recipe.hidden and not excluded_recipe_name(producer.name)
			and not belongs_to_target_family(producer.name, kind) and guaranteed_output(producer.output) then
			return true
		end
	end
	return false
end

---@param recipe table
---@param product table
---@return table[]?
local function recipe_icon_layers(recipe, product)
	if type(recipe.icons) == "table" and #recipe.icons > 0 then
		local copied = {}
		for _, layer in ipairs(recipe.icons) do
			copied[#copied + 1] = rules.copy_layer(layer)
		end
		return copied
	end
	if recipe.icon then
		return icon_layers(recipe)
	end
	return icon_layers(product)
end

---@param icons table[]
---@param mark string
---@return boolean
local function has_mark(icons, mark)
	for _, layer in ipairs(icons) do
		if layer.icon == mark then
			return true
		end
	end
	return false
end

---@param recipe table
---@param icons table[]
---@param mark string
---@return boolean
local function apply_mark(recipe, icons, mark)
	if has_mark(icons, mark) then
		return false
	end
	icons[#icons + 1] = {icon = mark, icon_size = 64, scale = 0.5, shift = {0, 0}}
	recipe.icons = icons
	recipe.icon, recipe.icon_size = nil, nil
	return true
end

---@param name string
---@param recipe table
---@param kind string
---@param product_index table<string, table[]>
---@return boolean
local function apply_to_recipe(name, recipe, kind, product_index)
	local outputs = recipe_outputs(recipe)
	local product_entry = main_product_entry(recipe, outputs)
	if not product_entry then
		log("razi-protocol: author mark " .. kind .. " skipped " .. name .. ": product not found")
		return false
	end
	local product = product_prototype(product_entry)
	if not product then
		log("razi-protocol: author mark " .. kind .. " skipped " .. name .. ": product prototype not found")
		return false
	end
	local icons = recipe_icon_layers(recipe, product)
	if not icons then
		log("razi-protocol: author mark " .. kind .. " skipped " .. name .. ": product icon not found")
		return false
	end
	local explicit = explicit_targets[name] ~= nil
	if not explicit then
		local product_icons = icon_layers(product)
		if not product_icons or not rules_same_art(icons, product_icons) then
			log("razi-protocol: author mark " .. kind .. " skipped " .. name .. ": recipe icon differs from product")
			return false
		end
		if not has_other_guaranteed_recipe(name, product_entry, kind, product_index) then
			return false
		end
	end
	local mark = kind == "foliax" and foliax_mark or obsidiax_mark
	if not apply_mark(recipe, icons, mark) then
		return false
	end
	log("razi-protocol: author mark " .. kind .. " added to " .. name)
	return true
end

---@return integer, integer
function M.data_final_fixes()
	local foliax_changed, obsidiax_changed = 0, 0
	local recipes = data.raw.recipe or {}
	local product_index = producers_by_product(recipes)
	for name, recipe in pairs(recipes) do
		local kind = target_kind(name)
		if kind and not recipe.hidden and not owned_recipes[name] then
			if apply_to_recipe(name, recipe, kind, product_index) then
				if kind == "foliax" then
					foliax_changed = foliax_changed + 1
				else
					obsidiax_changed = obsidiax_changed + 1
				end
			end
		end
	end
	log("razi-protocol: author marks changed F " .. foliax_changed .. ", O " .. obsidiax_changed)
	return foliax_changed, obsidiax_changed
end

return M
