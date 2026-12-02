local M = {}

-- BZ Tin puts tin-plate into superconductor (bztin/tin-recipe-updates.lua:24-26), and electromagnetic science needs
-- superconductors. Its own way to tin on Fulgora is the scrap: tinned cable instead of copper cable and solder
-- (:6-15). razi pins the BZ recipe bypass with scrap-recycling (common/pinned_foreign_settings.lua), so those scrap
-- changes never happen and Fulgora has no renewable tin. Tin ore comes back into the scrap instead, at 1.5 %: one
-- electromagnetic science pack takes 2.5 tin, and holmium ore drops at 1 % (space-age recipe.lua, scrap-recycling).
-- This runs in data-updates, before Rigor Module copies scrap-recycling in its data-final-fixes
-- (rigor-module/data-final-fixes.lua:440-475), so the rigor copies get the tin as well.
local TIN_PROBABILITY = 0.015

function M.data_updates()
	-- BZ's setting leaves other mods' recipes alone, so skip this recipe change too.
	if require("prototypes.compatibility.common.bz_vanilla_recipes").enabled() then
		return
	end

	if not (mods and mods["bztin"] and mods["space-age"]) then
		return
	end

	local raw = data and data.raw or {}
	local recipe = (raw.recipe or {})["scrap-recycling"]
	if not (recipe and recipe.results and (raw.item or {})["tin-ore"]) then
		return
	end

	for _, result in pairs(recipe.results) do
		if result.name == "tin-ore" or result.name == "tin-plate" or result.name == "solder"
			or result.name == "tinned-cable" then
			return
		end
	end

	table.insert(recipe.results, {
		type = "item",
		name = "tin-ore",
		amount = 1,
		independent_probability = TIN_PROBABILITY,
		show_details_in_recipe_tooltip = false,
	})
	if log then
		log("razi-protocol: bz: scrap-recycling gives tin-ore at " .. TIN_PROBABILITY)
	end
end

return M
