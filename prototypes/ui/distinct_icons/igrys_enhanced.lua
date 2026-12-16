local M = {}
local rules = require("prototypes.ui.distinct_icons.rules")
local final_icons = require("prototypes.ui.distinct_icons.final_icons")
local queue_icons = require("prototypes.ui.distinct_icons.queue_icons.init")

local star_icon = "__base__/graphics/icons/signal/signal-star.png"
local compute_icon = "__Solar-Halo__/computer/compute.png"
local star_layer = {icon = star_icon, icon_size = 64, scale = 0.28125, shift = {9, -9}}
local compute_layer = {icon = compute_icon, icon_size = 64, scale = 0.28125, shift = {-9, -9}}

local owned_recipes = {}
for _, record in ipairs(final_icons.records) do
	if record.type == "recipe" then owned_recipes[record.name] = true end
end
for _, record in ipairs(queue_icons) do
	if record.type == "recipe" then owned_recipes[record.name] = true end
end

---@param entry table
---@return string?
local function entry_name(entry)
	return entry.name or entry[1]
end

---@param recipe table
---@return table[]
local function recipe_results(recipe)
	if recipe.results then return recipe.results end
	if recipe.result then
		return {{type = recipe.result_type or "item", name = recipe.result}}
	end
	return {}
end

---@param recipe table
---@return table?
local function main_product_entry(recipe)
	local outputs = recipe_results(recipe)
	if recipe.main_product then
		for _, output in ipairs(outputs) do
			if entry_name(output) == recipe.main_product then return output end
		end
		return {name = recipe.main_product}
	end
	if #outputs == 1 then return outputs[1] end
	return nil
end

---@param entry table
---@return table?
local function product_prototype(entry)
	local name = entry_name(entry)
	if not name then return nil end
	local candidates = {}
	if entry.type == "fluid" then
		candidates = {"fluid"}
	elseif entry.type == "item" then
		candidates = {"item", "module", "tool", "ammo", "armor", "capsule", "gun", "selection-tool",
			"rail-planner", "item-with-entity-data", "item-with-tags", "item-with-label", "item-with-inventory",
			"blueprint", "blueprint-book", "deconstruction-item", "upgrade-item", "spidertron-remote",
			"copy-paste-tool", "space-platform-starter-pack"}
	end
	for _, prototype_type in ipairs(candidates) do
		local prototype = data.raw[prototype_type] and data.raw[prototype_type][name]
		if prototype then return prototype end
	end
	for prototype_type, prototypes in pairs(data.raw) do
		if prototype_type ~= "recipe" and prototype_type ~= "technology" and type(prototypes) == "table" then
			local prototype = prototypes[name]
			if prototype and (prototype.icon or prototype.icons) then return prototype end
		end
	end
	return nil
end

---@param layers table[]
---@return table[]
local function copy_layers(layers)
	local copied = {}
	for _, layer in ipairs(layers) do
		copied[#copied + 1] = rules.copy_layer(layer)
	end
	return copied
end

---@param prototype table
---@return table[]?
local function icon_layers(prototype)
	if prototype.icons and #prototype.icons > 0 then return copy_layers(prototype.icons) end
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

---@param recipe table
---@return boolean
local function has_magic_fluid(recipe)
	for _, ingredient in ipairs(recipe.ingredients or {}) do
		if entry_name(ingredient) == "igrys-magic-fluid" then return true end
	end
	return false
end

---@param name string
---@return boolean
local function is_enhanced_recipe(name)
	return name:sub(1, 6) == "igrys-" and name:sub(-9) == "-enhanced"
end

---@param recipe table
---@return boolean
local function uses_halo_pair(recipe)
	local ingredients = recipe.ingredients or {}
	if #ingredients ~= 2 then return false end
	local has_halo, has_magic = false, false
	for _, ingredient in ipairs(ingredients) do
		local name = entry_name(ingredient)
		has_halo = has_halo or name == "halo-compute"
		has_magic = has_magic or name == "igrys-magic-fluid"
	end
	return has_halo and has_magic
end

---@param icons table[]
---@return boolean, boolean
local function present_marks(icons)
	local has_star, has_compute = false, false
	for _, layer in ipairs(icons) do
		has_star = has_star or layer.icon == star_icon
		has_compute = has_compute or layer.icon == compute_icon
	end
	return has_star, has_compute
end

---@return integer
function M.data_final_fixes()
	local changed = 0
	for name, recipe in pairs(data.raw.recipe or {}) do
		if is_enhanced_recipe(name) and has_magic_fluid(recipe) then
			local add_compute = not owned_recipes[name] and mods and mods["Solar-Halo"] ~= nil
				and uses_halo_pair(recipe)
			local icons = icon_layers(recipe)
			if not icons then
				local product = main_product_entry(recipe)
				local prototype = product and product_prototype(product)
				icons = prototype and icon_layers(prototype) or nil
				if not icons then
					log("razi-protocol: Igrys enhanced icon skipped " .. name .. ": main product icon not found")
				end
			end
			if icons then
				local has_star, has_compute = present_marks(icons)
				if not has_star then icons[#icons + 1] = rules.copy_layer(star_layer) end
				if add_compute and not has_compute then icons[#icons + 1] = rules.copy_layer(compute_layer) end
				if not has_star or (add_compute and not has_compute) or not (recipe.icons or recipe.icon) then
					recipe.icons = icons
					recipe.icon, recipe.icon_size = nil, nil
					changed = changed + 1
					log("razi-protocol: Igrys enhanced icon added to " .. name)
				end
			end
		end
	end
	log("razi-protocol: Igrys enhanced icons changed " .. changed)
	return changed
end

return M
