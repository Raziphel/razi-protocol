-- Krastorio2_2.1.4/scripts/intergalactic-transceiver.lua:527-530 replaces the transceiver while its GUI can stay open.
-- Krastorio 2 fixed this in 4d1ffd40 by closing the windows first; remove this workaround when razi requires 2.1.5.
local transceiver_window = {}

local MOD_NAME = "Krastorio2"
local WINDOW_NAME = "kr_intergalactic_transceiver_window"

---@return boolean
function transceiver_window.is_needed()
	local version = script.active_mods[MOD_NAME]
	return version ~= nil and helpers.compare_versions(version, "2.1.5") < 0
end

---@param event table on_cutscene_waypoint_reached
function transceiver_window.on_cutscene_waypoint_reached(event)
	if event.waypoint_index ~= 2 then
		return
	end

	local event_player = game.get_player(event.player_index)
	if not event_player then
		return
	end

	local closed = 0
	for _, player in pairs(game.players) do
		if player.force == event_player.force then
			local window = player.gui.screen[WINDOW_NAME]
			if window and window.valid then
				player.opened = nil
				closed = closed + 1
			end
		end
	end

	if closed > 0 then
		log("razi-protocol: closed the transceiver window of " .. closed
			.. " players before the transceiver is replaced")
	end
end

return transceiver_window
