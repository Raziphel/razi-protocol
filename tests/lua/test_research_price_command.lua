-- /razi-research-price, without a Factorio binary.
-- Run from the mod root: lua5.2 tests/lua/test_research_price_command.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function key(message)
	-- Replies are {"razi-research-price.message", {"razi-research-price.<key>", ...}}.
	return type(message) == "table" and type(message[2]) == "table" and message[2][1] or nil
end

local replies, broadcast, logged, console = {}, {}, {}, {}
local player = { index = 1, valid = true, admin = false,
	print = function(message) replies[#replies + 1] = message end }
local difficulty = { technology_price_multiplier = 1 }
rawset(_G, "game", {
	difficulty_settings = difficulty,
	get_player = function(index)
		if index == 1 then
			return player
		end
	end,
	print = function(message) broadcast[#broadcast + 1] = message end,
})
rawset(_G, "rcon", { print = function(message) console[#console + 1] = message end })
rawset(_G, "log", function(message) logged[#logged + 1] = message end)
rawset(_G, "prototypes", { mod_data = { ["razi-difficulty"] = { data = { technology_price_multiplier = 1.75 } } } })

local M = require("scripts.commands.research_price")
local function command(parameter, index)
	M.command({ name = "razi-research-price", tick = 0, player_index = index, parameter = parameter })
	return replies[#replies]
end

-- Anyone may read the price.
local reply = command(nil, 1)
check(key(reply) == "razi-research-price.status", "No argument must print the status")
check(reply[2][2] == 1 and reply[2][3] == 1.75, "The status must show the live and the level price")

-- Only admins change it.
check(key(command("3", 1)) == "razi-research-price.admin-only", "A non-admin must not change the price")
check(difficulty.technology_price_multiplier == 1, "A refused change must leave the price alone")

player.admin = true
check(key(command("abc", 1)) == "razi-research-price.usage", "A word must print the usage")
check(key(command("0", 1)) == "razi-research-price.usage", "Zero is below the engine minimum")
check(key(command("100001", 1)) == "razi-research-price.usage", "The engine maximum is 100000")
check(difficulty.technology_price_multiplier == 1, "Invalid input must leave the price alone")

command(" 2.5 ", 1)
check(difficulty.technology_price_multiplier == 2.5, "A number must set the price")
check(key(broadcast[#broadcast]) == "razi-research-price.changed", "A change must be announced to everyone")
check(logged[#logged] == "razi-protocol: technology price multiplier 1 -> 2.5 (command)", "A change must be logged")

command("LEVEL", 1)
check(difficulty.technology_price_multiplier == 1.75, "level must set the price of the Razi difficulty level")
check(key(command("level", 1)) == "razi-research-price.unchanged", "The same value must not be written twice")

-- The server console has no player and acts as admin.
local before = #console
M.command({ name = "razi-research-price", tick = 0, parameter = "4" })
check(difficulty.technology_price_multiplier == 4, "The server console may change the price")
local status_logs = #logged
M.command({ name = "razi-research-price", tick = 0, parameter = "" })
check(#console == before + 1 and key(console[#console]) == "razi-research-price.status",
	"Console replies must go to rcon")
check(#logged == status_logs + 1 and key(logged[#logged]) == "razi-research-price.status",
	"Console replies must also be written to the log")

-- Without the mod-data entry, level cannot be resolved.
rawset(_G, "prototypes", { mod_data = {} })
check(key(command("level", 1)) == "razi-research-price.no-level", "A missing level must be reported")
check(difficulty.technology_price_multiplier == 4, "A missing level must leave the price alone")
reply = command("", 1)
check(reply[2][3][1] == "razi-research-price.unknown", "The status must say the level is unknown")

print("test_research_price_command: ok")
