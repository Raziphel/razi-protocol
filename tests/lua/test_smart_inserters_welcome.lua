---@diagnostic disable: lowercase-global, missing-fields
-- Checks that a new player is told about the Smart Inserters panel and hotkeys only when the mod is active.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function new_player()
	local player = { valid = true, printed = {} }
	function player.print(message)
		player.printed[#player.printed + 1] = message
	end
	return player
end

local function load_welcome(active)
	rawset(_G, "script", { active_mods = active and { Smart_Inserters = "2.1.0" } or {} })
	package.loaded["scripts.compatibility.Smart_Inserters.welcome"] = nil
	return require("scripts.compatibility.Smart_Inserters.welcome")
end

local player = new_player()
load_welcome(true).on_player_created(player)
check(#player.printed == 1 and player.printed[1][1] == "smart-inserters.welcome", "the welcome is printed with Smart Inserters")

player = new_player()
load_welcome(false).on_player_created(player)
check(#player.printed == 0, "nothing is printed without Smart Inserters")

load_welcome(true).on_player_created(nil)

-- The player events call it, and both languages have the text.
local file = assert(io.open("scripts/events/players.lua", "r"))
local source = file:read("*a")
file:close()
check(source:find("smart_inserters_welcome.on_player_created(player)", 1, true), "player creation prints the welcome")
for _, language in ipairs({ "en", "ru" }) do
	file = assert(io.open("locale/" .. language .. "/compat.cfg", "r"))
	source = file:read("*a")
	file:close()
	check(source:find("[smart-inserters]\nwelcome=", 1, true), language .. " has the welcome")
end

print("test_smart_inserters_welcome: ok")
