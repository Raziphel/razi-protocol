-- Disables 248k Redux white-hole duplication recipes for existing forces in saves
-- that already loaded 248k before prototypes/compatibility/248k-Redux/white_hole.lua.
local M = {}

local recipe_prefix = "gr_white_hole_cycle_"

local function has_recipe_prefix(name)
	return name:sub(1, #recipe_prefix) == recipe_prefix
end

function M.run()
	if not (script and script.active_mods and script.active_mods["248k-Redux"]) then
		return 0
	end

	local disabled = 0
	for _, force in pairs(game and game.forces or {}) do
		for name, recipe in pairs(force.recipes or {}) do
			if has_recipe_prefix(name) and recipe.enabled then
				recipe.enabled = false
				disabled = disabled + 1
			end
		end
	end

	if disabled > 0 and log then
		log("razi-protocol: 248k: disabled " .. disabled .. " white-hole cycle recipes for existing forces")
	end

	return disabled
end

return M
