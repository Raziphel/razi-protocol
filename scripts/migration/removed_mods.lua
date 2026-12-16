-- Mods that were recommended by razi and that a player may turn off in a running game. The game removes their
-- prototypes before any script runs, so razi can only say what happened.
local M = {}

M.watched = {
	-- Names are sorted bytewise (uppercase before lowercase); insert new names in their sorted position.
	"248k-Redux",
	"Abacayba_Moon_of_Nauvis",
	"Aircraft-space-age",
	"Cerys-Moon-of-Fulgora",
	"Cold_biters",
	"Explosive_biters",
	"Fulgora_Replicators",
	"Imersite-Asteroids",
	"LithiumBattery",
	"Rocket-Silo-Construction",
	"Smart_Inserters",
	"Solar-Halo",
	"VehicleWagon2",
	"VoidProcessing-Updated",
	"aai-industry",
	"aai-loaders",
	"aai-signal-transmission",
	"biological-machines-promethium-belts",
	"biological-machines-reinforced-wall",
	"bzcarbon",
	"bzlead",
	"bzsilicon",
	"bztin",
	"bztitanium",
	"bzzirconium",
	"chemistry-tab",
	"even-distribution-fork",
	"exotic-space-industries-razi",
	"frozeta-nuclear-winter",
	"lignumis",
	"mech-armor-expanded",
	"moon-eneas",
	"nuclear-steps",
	"omni",
	"planet-express",
	"planet-ferrum",
	"planet-rabbasca",
	"rabbasca-underground",
	"shchierbin",
	"shield-projector",
	"skewer_shattered_planet",
	"space-route-overlay",
	"sun_heat_and_cooling",
	"terrapalus-updated",
	"upgraded-rocket-turrets",
	"yi_railway",
}

---@param event ConfigurationChangedData
---@param nauvis_changed boolean the map generation of Nauvis changed in this configuration change
---@return string[] removed names of the watched mods that were removed, sorted
function M.on_configuration_changed(event, nauvis_changed)
	local removed = {}
	local mod_changes = event.mod_changes or {}
	for _, name in ipairs(M.watched) do
		local change = mod_changes[name]
		if change and change.old_version ~= nil and change.new_version == nil then
			removed[#removed + 1] = name
		end
	end

	if #removed == 0 then return removed end

	local names = table.concat(removed, ", ")
	log("razi-protocol: removed mods: " .. names)
	game.print({"razi-removed-mods.removed", names})
	if nauvis_changed then
		game.print({"razi-removed-mods.nauvis-resources"})
	end

	return removed
end

return M
