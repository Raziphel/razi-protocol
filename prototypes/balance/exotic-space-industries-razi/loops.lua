local M = {}

-- Rule from 2026-11-10: close loops that break even at or below +100 % productivity on one recipe.
-- The ESI recipes below are defined in exotic-space-industries-razi/scripts/data-final-updates/final-recipe-fixes.lua:579-633,
-- exotic-space-industries-razi/prototypes/dark_age/dark_prototypes.lua:103,118, and
-- exotic-space-industries-razi/prototypes/steam_age/steam_prototypes.lua:358,
-- exotic-space-industries-razi/prototypes/electricity_age/electricity_prototypes.lua:422,538,730,765,
-- exotic-space-industries-razi/prototypes/electricity_age/arc-furnace.lua:336,385,418,
-- exotic-space-industries-razi/prototypes/quantum_age/quantum_prototypes.lua:1637, and
-- exotic-space-industries-razi/prototypes/computer_age/computer_prototypes.lua:827.
local fixes = {
	-- ei-gear-to-plates with iron-gear-wheel breaks even at +100 %.
	{ recipe = "ei-gear-to-plates", ingredient = { "iron-gear-wheel", 2, 4 } },
	-- ei-crushed-brick with stone-brick and moon-eneas's advanced-stone-chiseling (2.5 bricks per stone) broke even at 0…+100 %.
	{ recipe = "ei-crushed-brick", ingredient = { "stone-brick", 1, 5 } },
	-- ei-lube-destilation with lubricant breaks even at +33 %.
	{ recipe = "ei-lube-destilation", result = { "heavy-oil", 15, 5 } },
	-- Remelting mechanical parts breaks even at +100 % for iron and 0 % for copper.
	{ recipe = "ei-iron-stick-to-iron-parts", ingredient = { "iron-stick", 2, 4 } },
	{ recipe = "ei-iron-mechanical-parts" },
	{ recipe = "ei-copper-mechanical-parts" },
	{ recipe = "ei-steel-mechanical-parts" },
	{ recipe = "ei-molten-iron-mechanical-parts" },
	{ recipe = "ei-molten-copper-mechanical-parts" },
	{ recipe = "ei-molten-steel-mechanical-parts" },
	-- The sulfur water loop breaks even at 0 %.
	{ recipe = "ei-acidic-water-crushed-sulfur" },
	{ recipe = "ei-acidic-water-sulfur" },
	-- Recycling bio magnets and electronic parts breaks even at +20 %.
	{ recipe = "ei-bio-magnet" },
	{ recipe = "ei-bio-electronic-parts" },
}

local function change_amount(entries, name, expected, replacement)
	for _, entry in ipairs(entries or {}) do
		if (entry.name or entry[1]) == name then
			local amount = entry.amount or entry[2]
			if amount == expected then
				if entry.amount ~= nil then
					entry.amount = replacement
				else
					entry[2] = replacement
				end
				return true
			end
		end
	end
	return false
end

function M.data_final_fixes()
	if not (mods and mods["exotic-space-industries-razi"]) then
		return
	end

	for _, fix in ipairs(fixes) do
		local recipe = (data.raw.recipe or {})[fix.recipe]
		if recipe then
			local changes = {}
			if fix.ingredient and change_amount(recipe.ingredients, fix.ingredient[1], fix.ingredient[2], fix.ingredient[3]) then
				changes[#changes + 1] = fix.ingredient[1] .. " " .. fix.ingredient[2] .. " -> " .. fix.ingredient[3]
			end
			if fix.result and change_amount(recipe.results, fix.result[1], fix.result[2], fix.result[3]) then
				changes[#changes + 1] = fix.result[1] .. " " .. fix.result[2] .. " -> " .. fix.result[3]
			end
			if recipe.maximum_productivity == nil then
				recipe.maximum_productivity = 0
				changes[#changes + 1] = "maximum_productivity nil -> 0"
			end
			if #changes > 0 and log then
				log("razi-protocol: esi: " .. fix.recipe .. ": " .. table.concat(changes, ", "))
			end
		end
	end
end

return M
