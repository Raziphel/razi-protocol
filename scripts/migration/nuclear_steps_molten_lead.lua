-- Unlock the separate recipe for old forces that already researched the fast reactor.
-- planet-ferrum 0.1.6 also reapplies researched technology effects on configuration change (control.lua:208-210).
local M = {}

local TECHNOLOGY = "nuclear-steps-fast-neutron-reactor"
local RECIPE = "razi-nuclear-steps-molten-lead"

function M.run()
	if not (script and script.active_mods and script.active_mods["nuclear-steps"]) then
		return 0
	end

	local unlocked = 0
	for _, force in pairs(game and game.forces or {}) do
		local technology = force.technologies and force.technologies[TECHNOLOGY]
		local recipe = force.recipes and force.recipes[RECIPE]
		if technology and technology.researched and recipe and not recipe.enabled then
			recipe.enabled = true
			unlocked = unlocked + 1
		end
	end

	if unlocked > 0 then
		log("razi-protocol: unlocked the Nuclear Steps molten-lead recipe for " .. unlocked .. " researched forces")
	end
	return unlocked
end

return M
