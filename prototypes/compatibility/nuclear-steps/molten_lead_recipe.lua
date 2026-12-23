-- Nuclear Steps 0.4.2–0.4.4 loads before Muria, while 0.4.5 and newer can load after Muria with Space Route Overlay.
-- Restore Muria's recipe at data stage so later updates retain hydrogen instead of replacing it with kr-hydrogen.
local molten_lead_recipe = {}

local OLD_RECIPE = "molten-lead"
local NEW_RECIPE = "razi-nuclear-steps-molten-lead"
local FAST_REACTOR = "nuclear-steps-fast-neutron-reactor"
local CATEGORY = "high-energy-processing"

local function has_category(recipe, wanted)
	if recipe.category == wanted then
		return true
	end
	for _, category in ipairs(recipe.categories or {}) do
		if category == wanted then
			return true
		end
	end
	return false
end

function molten_lead_recipe.data()
	local recipes = data.raw.recipe or {}
	---@type any
	local original = recipes[OLD_RECIPE]
	local technology = data.raw.technology and data.raw.technology["advanced-lead-processing"]
	local categories = data.raw["recipe-category"] or {}
	local fluids = data.raw.fluid or {}
	if not original or not has_category(original, CATEGORY) or not technology or not categories.leadworking or not fluids.hydrogen then
		return
	end

	local unlocks_original = false
	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == OLD_RECIPE then
			unlocks_original = true
			break
		end
	end
	if not unlocks_original then
		return
	end

	recipes[OLD_RECIPE] = {
		type = "recipe",
		name = OLD_RECIPE,
		icon = "__Muria-Graphics__/graphics/icons/molten-lead.png",
		enabled = false,
		subgroup = "muria-leadworking",
		order = "d",
		energy_required = 16,
		ingredients = {
			{type = "item", name = "lead", amount = 10},
			{type = "fluid", name = "hydrogen", amount = 100},
		},
		results = {{type = "fluid", name = "molten-lead", amount = 100}},
		allow_productivity = true,
		categories = {"leadworking"},
		auto_recycle = false,
	}
	log("razi-protocol: restored Muria's molten-lead recipe")
end

function molten_lead_recipe.data_final_fixes()
	if not (mods and mods["nuclear-steps"]) then
		return
	end

	local recipes = data.raw.recipe or {}
	local original = recipes[OLD_RECIPE]
	local technology = data.raw.technology and data.raw.technology[FAST_REACTOR]
	if not original or has_category(original, CATEGORY) or not technology then
		return
	end

	local unlocks_original = false
	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == OLD_RECIPE then
			unlocks_original = true
			break
		end
	end
	if not unlocks_original then
		return
	end

	if not recipes[NEW_RECIPE] then
		data:extend({{
			type = "recipe",
			name = NEW_RECIPE,
			icon = "__nuclear-steps-assets-1__/graphics/icons/molten-lead.png",
			icon_size = 64,
			localised_name = {"fluid-name.molten-lead"},
			enabled = false,
			ingredients = {{type = "item", name = "lead", amount = 1}},
			results = {{type = "fluid", name = "molten-lead", amount = 3}},
			energy_required = 1,
			categories = {CATEGORY},
			allow_productivity = true,
			auto_recycle = false,
			subgroup = "asteroid-0-intermediates",
			order = "g[molten-lead]",
		}})
		log("razi-protocol: added " .. NEW_RECIPE .. " to keep the Nuclear Steps lead recipe")
	end

	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == OLD_RECIPE then
			effect.recipe = NEW_RECIPE
		end
	end
	log("razi-protocol: " .. FAST_REACTOR .. " unlocks " .. NEW_RECIPE .. " without replacing Muria's " .. OLD_RECIPE)
end

return molten_lead_recipe
