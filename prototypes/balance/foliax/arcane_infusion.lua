-- The Foliax Arcane Infuser raises the quality of an item by one step with no loss
-- (foliax_3.0.13/prototypes/upcycling.lua:30-60), from chapter 1, up to legendary, and its recipes are enabled
-- from the start. Its technology is an ancestor of the Foliax rocket, so it cannot wait for a later chapter.
-- Keep it up to epic: the epic-to-legendary recipes go and the rest stop at epic. Science packs (any item a
-- technology takes in its unit) lose their infusion: a pack of higher quality holds more research.
-- Ribbonia researches with ordinary parts in its maintenance station (ribbonia_1.1.0/data-final-fixes.lua:38):
-- the inputs of that station are not packs and keep their infusion.
-- Run before compatibility.common.recipe_limit, which merges the steps of each item into one recipe.

local M = {}

local marker = "-arcane-infusion-"
local parts_lab = "ribbonia-maintenance-station"

local function note(message)
	if log then
		log("razi-protocol: foliax: " .. message)
	end
end

local function research_items()
	local items = {}
	for _, technology in pairs(data.raw.technology or {}) do
		for _, ingredient in ipairs(technology.unit and technology.unit.ingredients or {}) do
			local name = ingredient.name or ingredient[1]
			if name then
				items[name] = true
			end
		end
	end
	local lab = data.raw.lab and data.raw.lab[parts_lab]
	if lab then
		for _, name in ipairs(lab.inputs or {}) do
			items[name] = nil
		end
	else
		note("Arcane Infuser: no lab " .. parts_lab .. ", its ordinary parts count as science packs")
	end
	return items
end

local function remove_recipe(recipes, name, removed_recipes)
	recipes[name] = nil
	removed_recipes[name] = true
end

function M.data_final_fixes()
	if not (mods and mods["foliax"] and data.raw.quality and data.raw.quality.epic) then
		return
	end
	local recipes = data.raw.recipe or {}
	local packs = research_items()
	local removed_top, removed_packs, capped = 0, 0, 0
	local removed_recipes = {}
	local names = {}
	for name in pairs(recipes) do
		if name:find(marker, 1, true) then
			names[#names + 1] = name
		end
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local item, from = name:match("^(.*)%-arcane%-infusion%-(.+)$")
		if item and from == "epic" then
			remove_recipe(recipes, name, removed_recipes)
			removed_top = removed_top + 1
		elseif item and packs[item] then
			remove_recipe(recipes, name, removed_recipes)
			removed_packs = removed_packs + 1
		elseif item then
			for _, result in ipairs(recipes[name].results or {}) do
				if result.quality_change == 1 and result.quality_max == "legendary" then
					result.quality_max = "epic"
					capped = capped + 1
				end
			end
		end
	end

	-- This pass removes recipes and unlock effects only; collect names first, then scan technologies once.
	if next(removed_recipes) then
		for _, technology in pairs(data.raw.technology or {}) do
			local effects = technology.effects
			if effects then
				for index = #effects, 1, -1 do
					local effect = effects[index]
					if effect.type == "unlock-recipe" and removed_recipes[effect.recipe] then
						table.remove(effects, index)
					end
				end
			end
		end
	end
	note("Arcane Infuser: " .. removed_top .. " epic-to-legendary recipes and " .. removed_packs
		.. " science pack recipes removed, " .. capped .. " recipes stop at epic")
end

return M
