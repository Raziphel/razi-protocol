-- /razi-report, without a Factorio binary.
-- Run from the mod root: lua5.2 tests/lua/test_razi_report_command.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local failures = {}
local function check(ok, message)
	if not ok then
		failures[#failures + 1] = message
	end
end

local output, replies = {}, {}
local force = { index = 1 }
local player = {
	index = 1,
	valid = true,
	force = force,
	print = function(message)
		replies[#replies + 1] = message
	end,
}

rawset(_G, "script", {
	active_mods = {
		["razi-protocol"] = "3.0.0",
		base = "2.0.72",
		["foreign-addon"] = "1.2.0",
		Smart_Inserters = "2.0.0",
	},
})
rawset(_G, "prototypes", {
	mod_setting = {
		["razi-difficulty-preset"] = { mod = "razi-protocol", setting_type = "startup", default_value = "normal" },
		["razi-pollution-pressure"] = { mod = "razi-protocol", setting_type = "startup", default_value = "normal" },
		["foreign-addon-enabled"] = { mod = "foreign-addon", setting_type = "startup", default_value = true },
		["foreign-addon-runtime"] = { mod = "foreign-addon", setting_type = "runtime-global", default_value = false },
		["foreign-addon-player"] = { mod = "foreign-addon", setting_type = "runtime-per-user", default_value = false },
		["si-range-adder"] = { mod = "Smart_Inserters", setting_type = "startup", default_value = 1 },
		["foreign-addon-color-default"] = {
			mod = "foreign-addon", setting_type = "startup", default_value = { r = 1, g = 1, b = 1, a = 1 },
		},
		["foreign-addon-color-changed"] = {
			mod = "foreign-addon", setting_type = "startup", default_value = { r = 1, g = 1, b = 1, a = 1 },
		},
	},
})
rawset(_G, "settings", {
	startup = {
		["razi-difficulty-preset"] = { value = "nightmare" },
		["razi-pollution-pressure"] = { value = "normal" },
		["foreign-addon-enabled"] = { value = true },
		["si-range-adder"] = { value = 2 },
		["foreign-addon-color-default"] = { value = { r = 1, g = 1, b = 1, a = 1 } },
		["foreign-addon-color-changed"] = { value = { r = 0.25, g = 0.5, b = 0.75, a = 1 } },
	},
	global = {
		["foreign-addon-runtime"] = { value = true },
		["foreign-addon-player"] = { value = true },
	},
})
rawset(_G, "serpent", {
	line = function(value, options)
		check(options.compact == true and options.sortkeys == true, "Color settings must use compact, sorted serialization")
		local keys = {}
		for key in pairs(value) do
			keys[#keys + 1] = key
		end
		table.sort(keys)
		local fields = {}
		for _, key in ipairs(keys) do
			fields[#fields + 1] = key .. " = " .. tostring(value[key])
		end
		return "{" .. table.concat(fields, ", ") .. "}"
	end,
})
rawset(_G, "helpers", {
	write_file = function(path, contents, append, player_index)
		output[#output + 1] = {
			path = path,
			contents = contents,
			append = append,
			player_index = player_index,
		}
	end,
})
rawset(_G, "game", {
	forces = { player = force },
	get_player = function(index)
		if index == player.index then
			return player
		end
	end,
})

package.loaded["scripts.journal.data"] = {
	chapters = { { id = "legacy" }, { id = "recent" }, { id = "unfinished" } },
}
package.loaded["scripts.journal.chapter_timing"] = {
	get = function(given_force, kind, id)
		check(given_force == force and kind == "chapters", "Chapter lookups must use the player's chapter records")
		return ({ legacy = false, recent = 3600 })[id]
	end,
}

local report = require("scripts.commands.report")
report.command({ name = "razi-report", tick = 0, player_index = 1 })

check(#output == 1, "The command must write one report")
check(output[1].path == "razi-report.txt", "The report must use the expected script-output filename")
check(output[1].append == false and output[1].player_index == 1, "The report must replace the file for the requesting player")
check(output[1].contents:find("razi-protocol: 3.0.0", 1, true), "The report must include the Razi version")
check(output[1].contents:find("base: 2.0.72", 1, true), "The report must include the Factorio base version")

local contents = output[1].contents
local mods_start = assert(contents:find("mods:\n", 1, true)) + #"mods:\n"
local settings_start = assert(contents:find("\nsettings:\n", mods_start, true))
local mods = contents:sub(mods_start, settings_start)
check(mods:find("base 2.0.72", 1, true) < mods:find("foreign-addon 1.2.0", 1, true), "Mods must be sorted by name")
check(mods:find("foreign-addon 1.2.0", 1, true) < mods:find("razi-protocol 3.0.0", 1, true), "Mods must be sorted by name")

check(contents:find("razi-protocol: razi-difficulty-preset = nightmare", 1, true), "A changed Razi startup setting must be included")
check(contents:find("foreign-addon: foreign-addon-runtime = true", 1, true), "A changed foreign runtime-global setting must be included")
check(contents:find("Smart_Inserters: si-range-adder = 2", 1, true), "The setting prototype owner must be used when its prefix differs from the mod name")
check(not contents:find("foreign-addon-color-default", 1, true), "A color equal to its default must be omitted")
check(contents:find("foreign-addon: foreign-addon-color-changed = {a = 1, b = 0.75, g = 0.5, r = 0.25}", 1, true),
	"A changed color must be serialized instead of printing its table address")
check(not contents:find("razi-pollution-pressure", 1, true), "A setting at its default must be omitted")
check(not contents:find("foreign-addon-player", 1, true), "A runtime-per-user setting must be omitted")
check(contents:find("legacy = before tracking", 1, true), "A historical chapter must be marked before tracking")
check(contents:find("recent = 3600", 1, true), "A completed chapter must include its recorded tick")
check(not contents:find("unfinished", 1, true), "An unfinished chapter must be omitted")
check(replies[1] and replies[1][1] == "razi-report.saved", "The requesting player must be told the report was saved")

local console = {}
rawset(_G, "rcon", { print = function(message) console[#console + 1] = message end })
rawset(_G, "log", function(message) console[#console + 1] = message end)
report.command({ name = "razi-report", tick = 0, player_index = nil })
check(#output == 2 and output[2].player_index == 0, "The server console must write the shared report without a player index")
check(#console == 2 and console[1][1] == "razi-report.saved" and console[2][1] == "razi-report.saved",
	"The server console must be told through RCON and the log that the report was saved")

if #failures > 0 then
	error(table.concat(failures, "\n"), 0)
end

print("test_razi_report_command: ok")
