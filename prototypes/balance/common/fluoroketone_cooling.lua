local fluoroketone_cooling = {}

-- Fluoroketone goes round: cold cools a machine and comes back hot, 1:1, and a cooling recipe makes it cold again:
-- - fluoroketone-cooling (space-age prototypes/recipe.lua:2446) runs in the Obsidiax ice foundries (+25 % and +50 %).
--   Only Aquilo Overhaul keeps its product out of productivity (LithiumBattery prototypes/difficulty-updates.lua:119);
-- - simple-fluoroketone-cooling (ribbonia prototypes/recipes.lua:251-283) runs in chemistry machines, and the
--   electrochemical plant (+50 %) makes 150 cold of 100 hot;
-- - advanced-fluoroketone-cooling (Nexus prototypes/recipe.lua:550-566) marks 10 of its 100.
-- allow_productivity = false does not stop the base productivity of a machine; maximum_productivity = 0 does.
local recipes = { "fluoroketone-cooling", "simple-fluoroketone-cooling", "advanced-fluoroketone-cooling" }

function fluoroketone_cooling.data_final_fixes()
	for _, name in ipairs(recipes) do
		local recipe = data.raw.recipe[name]
		if recipe and recipe.maximum_productivity ~= 0 then
			recipe.maximum_productivity = 0
			log("razi-protocol: " .. name .. " takes no productivity")
		end
	end
end

return fluoroketone_cooling
