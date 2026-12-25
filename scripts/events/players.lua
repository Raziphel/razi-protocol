-- Players joining, being created and being removed.
local razi_safe_cheat = require("scripts.commands.safe_cheat")
local razi_journal = require("scripts.journal.journal")
local story = require("lib.story")
local welcome = require("scripts.story.welcome")
local cargo_orders = require("scripts.cargo.orders")
local transceiver_window = require("scripts.compatibility.Krastorio2.transceiver_window")

local players = {}

function players.register(events)
	events:on_event(defines.events.on_player_removed, function(event)
		razi_journal.on_removed(event.player_index)
		razi_safe_cheat.on_player_removed(event.player_index)
		welcome.on_player_removed(event.player_index)
		story.on_removed(event.player_index)
		cargo_orders.cleanup(event.player_index)
	end)
	events:on_event(defines.events.on_player_joined_game, function(event)
		local player = game.get_player(event.player_index)
		if player then
			razi_journal.sync(player)
			razi_journal.refresh_player_window(player)
			welcome.on_player_joined(player)
		end
	end)
	events:on_event(defines.events.on_player_changed_force, function(event)
		local player = game.get_player(event.player_index)
		if player then
			razi_journal.sync(player)
			razi_journal.refresh_player_window(player, true)
		end
	end)
	events:on_event(defines.events.on_player_created, function(event)
		local player = game.get_player(event.player_index)
		if player then
			razi_journal.sync(player)
			welcome.on_player_created(player)
		end
	end)
	events:on_event(defines.events.on_cutscene_finished, function(event)
		local player = game.get_player(event.player_index)
		if player then
			welcome.on_cutscene_ended(player)
		end
	end)
	events:on_event(defines.events.on_cutscene_cancelled, function(event)
		local player = game.get_player(event.player_index)
		if player then
			welcome.on_cutscene_ended(player)
		end
	end)
	if transceiver_window.is_needed() then
		events:on_event(defines.events.on_cutscene_waypoint_reached, function(event)
			transceiver_window.on_cutscene_waypoint_reached(event)
		end)
	end
end

return players
