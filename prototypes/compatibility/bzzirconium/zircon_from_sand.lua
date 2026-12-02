local M = {}
local helpers = require("prototypes.fixes.common.progression_helpers")

-- Offer a sand route for the bzzirconium deposit and its mine-entity research (bzzirconium/zircon.lua:24-44; bzzirconium/zirconium-recipe.lua:147-158).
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

local function has_sand_research_trigger(trigger)
	if not trigger or trigger.type ~= "craft-item" or trigger.item ~= "kr-sand" then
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
	if not (mods and mods["bzzirconium"]) then
		return
	end

	local raw = data and data.raw or {}
	local items = raw.item or {}
	local technologies = raw.technology or {}
	local recipes = raw.recipe or {}
	local recipe_categories = raw["recipe-category"] or {}
	local zircon = items.zircon
	local sand = items["kr-sand"]
	local technology = technologies["zirconia-processing"]
	if not zircon or not sand or not recipe_categories["advanced-crafting"] or not technology
		or not technologies["kr-stone-processing"] then
		return
	end

	local recipe_name = "razi-zircon-from-sand"
	if not recipes[recipe_name] then
		local icons = {}
		append_icons(icons, zircon, 32)
		append_icons(icons, sand, 16, { -8, -8 })
		data:extend({
			{
				type = "recipe",
				name = recipe_name,
				categories = { "advanced-crafting" },
				energy_required = 2,
				-- Using six sand per zircon keeps the matter round trip below break-even: 1.17 matter -> 10 sand
				-- (Krastorio2/prototypes/updates/generate-matter-recipes.lua:154-159) -> zircon -> 0.6 matter per zircon (bzzirconium/zircon-matter.lua:5-16).
				ingredients = { { type = "item", name = "kr-sand", amount = 6 } },
				results = { { type = "item", name = "zircon", amount = 1 } },
				enabled = false,
				-- Base productivity of a machine applies even without allow_productivity (balance/common/water_loop.lua):
				-- +50 % already turns the round trip into a gain.
				allow_productivity = false,
				maximum_productivity = 0,
				auto_recycle = false,
				localised_name = { "item-name.zircon" },
				subgroup = zircon.subgroup,
				order = (zircon.order or "") .. "-b[razi-sand]",
				icons = icons,
			},
		})
		log_change("added recipe " .. recipe_name)
	end

	if not has_sand_research_trigger(technology.research_trigger) then
		technology.research_trigger = { type = "craft-item", item = "kr-sand" }
		log_change("zirconia-processing research trigger changed to crafting kr-sand")
	end
	-- Keep the research trigger-only; bzzirconium's any-planet-start branch may add a unit (bzzirconium/data-updates.lua:17-29).
	if technology.unit then
		technology.unit = nil
		log_change("removed unit from zirconia-processing")
	end
	if not same_list(technology.prerequisites, { "kr-stone-processing" }) then
		technology.prerequisites = { "kr-stone-processing" }
		log_change("zirconia-processing prerequisites replaced with kr-stone-processing")
	end
	if not helpers.technology_has_unlock(technology.name, recipe_name) then
		helpers.add_recipe_unlock(technology.name, recipe_name)
		log_change(technology.name .. " unlocks " .. recipe_name)
	end
end

return M
