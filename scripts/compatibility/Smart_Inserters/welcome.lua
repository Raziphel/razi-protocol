-- Smart_Inserters ships its hotkeys without keys (Smart_Inserters/data.lua:221-241, key_sequence = ""), so a new
-- player is told once where the inserter panel is and that the hotkeys need keys (locale/*/compat.cfg).

local welcome = {}

function welcome.on_player_created(player)
	if script.active_mods["Smart_Inserters"] and player and player.valid then
		player.print({ "smart-inserters.welcome" })
	end
end

return welcome
