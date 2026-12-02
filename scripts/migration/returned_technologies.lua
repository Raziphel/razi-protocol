-- Technologies that a mod takes out of the game and that come back unresearched when the mod is turned off.
--
-- BZ Titanium and BZ Carbon remove "uranium-mining" and put "fluid-mining" in its place (bztitanium 2.0.27,
-- data-final-fixes.lua:35, bzcarbon 2.0.23, data-final-fixes.lua:204, data-util.lua:437-450), so a save with them
-- forgets that it was researched. Krastorio 2 mines uranium ore only with that technology (prototypes/final-fixes/
-- add-resource-restrictions.lua:13-17) and stops the drills without it (scripts/resource-restrictions.lua:57-86).
-- "uranium-processing" needs "uranium-mining", so a force that has it had uranium mining too. The rule runs at every
-- configuration change: it also repairs a save that turned BZ off before.
local M = {}

-- Technology that comes back -> technology that cannot be researched without it.
M.returned = {
	["uranium-mining"] = "uranium-processing",
}

function M.on_configuration_changed()
	for _, force in pairs(game.forces) do
		for name, proof in pairs(M.returned) do
			local technology, later = force.technologies[name], force.technologies[proof]
			if technology and not technology.researched and later and later.researched and later.prerequisites[name] then
				technology.researched = true
				log("razi-protocol: " .. name .. " of " .. force.name .. " is researched again, " .. proof .. " needs it")
				force.print({"razi-removed-mods.researched-again", technology.localised_name})
			end
		end
	end
end

return M
