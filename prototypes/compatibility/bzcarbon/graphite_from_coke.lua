local M = {}
local helpers = require("prototypes.fixes.common.progression_helpers")

-- Offer coke as a mined-graphite replacement; bzcarbon/prototypes/graphite.lua:29-44 and Krastorio2/prototypes/recipes/smelting.lua:4-16.
local function log_change(message)
	if log then
		log("razi-protocol: nauvis resources: " .. message)
	end
end

local function append_icons(target, prototype, target_size, offset)
	local default_icon_size = prototype.icon_size or 64
	if prototype.icons then
		for _, source in ipairs(prototype.icons) do
			local icon = {}
			for key, value in pairs(source) do
				icon[key] = value
			end

			local icon_size = source.icon_size or default_icon_size
			icon.icon_size = icon_size
			icon.scale = target_size / icon_size
			if offset then
				local source_shift = source.shift or { 0, 0 }
				icon.shift = { source_shift[1] + offset[1], source_shift[2] + offset[2] }
			end
			target[#target + 1] = icon
		end
	elseif prototype.icon then
		local icon = {
			icon = prototype.icon,
			icon_size = default_icon_size,
			scale = target_size / default_icon_size,
		}
		if offset then
			icon.shift = { offset[1], offset[2] }
		end
		target[#target + 1] = icon
	end
end

local function same_list(left, right)
	if not left or #left ~= #right then
		return false
	end
	for index, value in ipairs(right) do
		if left[index] ~= value then
			return false
		end
	end
	return true
end

local function depends_on(technologies, technology_name, target_name, visited)
	if technology_name == target_name then
		return true
	end
	if visited[technology_name] then
		return false
	end
	visited[technology_name] = true

	local technology = technologies[technology_name]
	for _, prerequisite in ipairs(technology and technology.prerequisites or {}) do
		if depends_on(technologies, prerequisite, target_name, visited) then
			return true
		end
	end
	return false
end

local function has_coke_research_trigger(trigger)
	if not trigger or trigger.type ~= "craft-item" or trigger.item ~= "kr-coke" then
		return false
	end
	for key in pairs(trigger) do
		if key ~= "type" and key ~= "item" then
			return false
		end
	end
	return true
end

function M.data_final_fixes()
	if not (mods and mods["bzcarbon"]) then
		return
	end

	local raw = data and data.raw or {}
	local items = raw.item or {}
	local technologies = raw.technology or {}
	local recipes = raw.recipe or {}
	local recipe_categories = raw["recipe-category"] or {}
	local graphite = items.graphite
	local coke = items["kr-coke"]
	local technology = technologies["graphite-processing"]
	local steel_technology = technologies["steel-processing"]
	if not graphite or not coke or not recipe_categories["advanced-crafting"] or not technology or not steel_technology then
		return
	end

	local recipe_name = "razi-graphite-from-coke"
	if not recipes[recipe_name] then
		local icons = {}
		append_icons(icons, graphite, 32)
		append_icons(icons, coke, 16, { -8, -8 })
		data:extend({
			{
				type = "recipe",
				name = recipe_name,
				categories = { "advanced-crafting" },
				energy_required = 3.2,
				ingredients = { { type = "item", name = "kr-coke", amount = 2 } },
				results = { { type = "item", name = "graphite", amount = 1 } },
				enabled = false,
				allow_productivity = true,
				auto_recycle = false,
				localised_name = { "item-name.graphite" },
				subgroup = graphite.subgroup,
				order = (graphite.order or "") .. "-b[razi-coke]",
				icons = icons,
			},
		})
		log_change("added recipe " .. recipe_name)
	end

	if not has_coke_research_trigger(technology.research_trigger) then
		technology.research_trigger = { type = "craft-item", item = "kr-coke" }
		log_change("graphite-processing research trigger changed to crafting kr-coke")
	end
	if technology.unit then
		technology.unit = nil
		log_change("removed unit from graphite-processing")
	end
	-- bzcarbon makes steel-processing depend on graphite-processing; guard before reversing that edge (bzcarbon/carbon-recipe-updates.lua:4).
	if depends_on(technologies, "steel-processing", "graphite-processing", {}) then
		log_change("kept graphite-processing prerequisites because steel-processing depends on graphite-processing")
	elseif not same_list(technology.prerequisites, { "steel-processing" }) then
		technology.prerequisites = { "steel-processing" }
		log_change("graphite-processing prerequisites replaced with steel-processing")
	end
	if not helpers.technology_has_unlock(technology.name, recipe_name) then
		helpers.add_recipe_unlock(technology.name, recipe_name)
		log_change(technology.name .. " unlocks " .. recipe_name)
	end
end

return M
