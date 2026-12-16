local M = {}
local helpers = require("prototypes.fixes.common.progression_helpers")

-- Add a crafted source alongside K2's Nauvis mineral-water deposit (Krastorio2/prototypes/resources/mineral-water.lua:5-18).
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

function M.data_final_fixes()
	local raw = data and data.raw or {}
	local fluids = raw.fluid or {}
	local items = raw.item or {}
	local technologies = raw.technology or {}
	local recipes = raw.recipe or {}
	local recipe_categories = raw["recipe-category"] or {}
	local mineral_water = fluids["kr-mineral-water"]
	local water = fluids.water
	local sand = items["kr-sand"]
	local technology = technologies["kr-mineral-water-gathering"]
	if not mineral_water or not water or not sand or not recipe_categories.chemistry or not technology then
		return
	end

	local recipe_name = "razi-mineral-water"
	if not recipes[recipe_name] then
		local icons = {}
		append_icons(icons, mineral_water, 32)
		append_icons(icons, sand, 16, { -8, -8 })
		data:extend({
			{
				type = "recipe",
				name = recipe_name,
				categories = { "chemistry" },
				energy_required = 2,
				-- Sixty sand per 100 mineral water stays above the 53.6 sand that its 5 matter can return through stone
				-- crushing: 5 matter -> 14.29 stone (Krastorio2/prototypes/updates/generate-matter-recipes.lua:44-63),
				-- 3 stone -> 7.5 sand (Krastorio2/prototypes/recipes/crushing.lua:100-110), then +50 % base productivity
				-- in Crushing Industry's big-crusher (prototypes/entity/entities.lua:252-264). Mineral water yields 5 matter
				-- per 100 fluid (Krastorio2/prototypes/updates/generate-matter-recipes.lua:154-159).
				ingredients = {
					{ type = "fluid", name = "water", amount = 100 },
					{ type = "item", name = "kr-sand", amount = 60 },
				},
				results = { { type = "fluid", name = "kr-mineral-water", amount = 100 } },
				main_product = "kr-mineral-water",
				enabled = false,
				-- Base productivity of a machine applies even without allow_productivity (balance/common/water_loop.lua).
				allow_productivity = false,
				maximum_productivity = 0,
				auto_recycle = false,
				localised_name = { "fluid-name.kr-mineral-water" },
				subgroup = mineral_water.subgroup,
				order = (mineral_water.order or "") .. "-b[razi-sand]",
				icons = icons,
			},
		})
		log_change("added recipe " .. recipe_name)
	end

	-- Keep K2's research cost and trigger unchanged while adding the recipe unlock (Krastorio2/prototypes/technologies/chemical-science-pack.lua:247-260).
	if not helpers.technology_has_unlock(technology.name, recipe_name) then
		helpers.add_recipe_unlock(technology.name, recipe_name)
		log_change(technology.name .. " unlocks " .. recipe_name)
	end
end

return M
