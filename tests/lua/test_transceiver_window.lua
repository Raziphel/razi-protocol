package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then error(message, 2) end
end

local function window(valid)
	return {valid = valid}
end

local force = {}
local other_force = {}
local online = {
	connected = true,
	force = force,
	gui = {screen = {kr_intergalactic_transceiver_window = window(true)}},
	opened = {name = "transceiver"},
}
local offline = {
	connected = false,
	force = force,
	gui = {screen = {kr_intergalactic_transceiver_window = window(true)}},
	opened = {name = "transceiver"},
}
local without_window = {connected = true, force = force, gui = {screen = {}}, opened = {name = "other"}}
local other_force_player = {
	connected = true,
	force = other_force,
	gui = {screen = {kr_intergalactic_transceiver_window = window(true)}},
	opened = {name = "transceiver"},
}
local invalid_window = {
	connected = true,
	force = force,
	gui = {screen = {kr_intergalactic_transceiver_window = window(false)}},
	opened = {name = "other"},
}
local event_player = {force = force}
local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
rawset(_G, "script", {active_mods = {Krastorio2 = "2.1.4"}})
rawset(_G, "helpers", {compare_versions = function(left, right)
	local versions = {["2.1.4"] = 214, ["2.1.5"] = 215, ["2.2.0"] = 220}
	return versions[left] < versions[right] and -1 or (versions[left] > versions[right] and 1 or 0)
end})
rawset(_G, "game", {
	players = {online, offline, without_window, other_force_player, invalid_window},
	get_player = function(index) if index == 1 then return event_player end end,
})

local transceiver_window = require("scripts.compatibility.Krastorio2.transceiver_window")
check(transceiver_window.is_needed(), "the workaround should be needed for Krastorio 2 2.1.4")
transceiver_window.on_cutscene_waypoint_reached({player_index = 1, waypoint_index = 2})
check(online.opened == nil and offline.opened == nil,
	"all same-force players with a valid transceiver window should have it closed")
check(without_window.opened.name == "other" and other_force_player.opened.name == "transceiver",
	"players without the window or in another force should stay untouched")
check(invalid_window.opened.name == "other", "an invalid window should stay untouched")
check(#logs == 1 and logs[1] == "razi-protocol: closed the transceiver window of 2 players before the transceiver is replaced",
	"the workaround should log the number of windows it closed")

online.opened = {name = "transceiver"}
offline.opened = {name = "transceiver"}
transceiver_window.on_cutscene_waypoint_reached({player_index = 1, waypoint_index = 1})
check(online.opened and offline.opened and #logs == 1, "a waypoint other than two should be ignored")
transceiver_window.on_cutscene_waypoint_reached({player_index = 1, waypoint_index = 3})
check(online.opened and offline.opened and #logs == 1, "waypoint three should be ignored")
transceiver_window.on_cutscene_waypoint_reached({player_index = 99, waypoint_index = 2})
check(online.opened and #logs == 1, "an event without a player should be ignored")
online.gui.screen.kr_intergalactic_transceiver_window.valid = false
offline.gui.screen.kr_intergalactic_transceiver_window.valid = false
transceiver_window.on_cutscene_waypoint_reached({player_index = 1, waypoint_index = 2})
check(#logs == 1, "the workaround should not log when no valid windows were closed")
online.gui.screen.kr_intergalactic_transceiver_window.valid = true
transceiver_window.on_cutscene_waypoint_reached({player_index = 1, waypoint_index = 2})
check(#logs == 2 and online.opened == nil,
	"closing one valid window should log exactly once")

script.active_mods.Krastorio2 = "2.1.5"
check(not transceiver_window.is_needed(), "the workaround should not be needed for Krastorio 2 2.1.5")
script.active_mods.Krastorio2 = nil
check(not transceiver_window.is_needed(), "the workaround should not be needed without Krastorio 2")

print("test_transceiver_window: ok")
