local transitions = {}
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

local function target_icons(target)
	local icons
	if type(target.icons) == "table" then
		icons = copy(target.icons)
	elseif type(target.icon) == "string" then
		icons = {{icon = target.icon, icon_size = target.icon_size}}
	end
	if icons then
		icons[#icons + 1] = {
			icon = "__base__/graphics/icons/arrows/right-arrow.png",
			icon_size = 64,
			scale = 0.25,
			shift = {-8, -8},
		}
	end
	return icons
end

local function recipe_name(from)
	return "razi-convert-" .. from:gsub("_", "-")
end

local function make_recipe(pair, target)
	local name = recipe_name(pair.from)
	return {
		type = "recipe",
		name = name,
		icons = target_icons(target),
		subgroup = target.subgroup,
		order = (target.order or "") .. "-z[razi-convert]",
		localised_name = {"recipe-name." .. name},
		localised_description = {"recipe-description.razi-convert-crushed-coal"},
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

function transitions.data_final_fixes(active)
	local recipes = {}
	for _, pair in ipairs(active) do
		if pair.kind == "items" and pair.runtime then
			local target = find_item(pair.to)
			if not target then
				error("Missing transition target item " .. pair.to .. " for " .. pair.from)
			end
			local prototype = make_recipe(pair, target)
			recipes[#recipes + 1] = prototype
			log("razi-protocol: added transition recipe " .. prototype.name .. " (" .. pair.from .. " -> " .. pair.to .. ")")
		end
	end
	if #recipes > 0 then
		data:extend(recipes)
	end
end

return transitions
