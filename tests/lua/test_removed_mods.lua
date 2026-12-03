---@diagnostic disable: lowercase-global, missing-fields, param-type-mismatch
-- Reports watched mods removed from a running save.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function same_array(actual, expected)
	if #actual ~= #expected then return false end
	for index, value in ipairs(expected) do
		if actual[index] ~= value then return false end
	end
	return true
end

local removed_mods = require("scripts.migration.removed_mods")

local function runtime()
	local calls = {prints = {}, logs = {}}
	rawset(_G, "game", {print = function(message)
		calls.prints[#calls.prints + 1] = message
	end})
	rawset(_G, "log", function(message)
		calls.logs[#calls.logs + 1] = message
	end)
	return calls
end

local function check_removal_message(message, names)
	check(type(message) == "table" and message[1] == "razi-removed-mods.removed" and message[2] == names,
		"The removed-mod message uses its locale key and the sorted mod names")
end

local calls = runtime()
local removed = removed_mods.on_configuration_changed({mod_changes = {
	bztin = {old_version = "2.1.16", new_version = nil},
}}, false)
check(same_array(removed, {"bztin"}), "Removing bztin is reported")
check(#calls.prints == 1, "Removing a watched mod prints one message")
check_removal_message(calls.prints[1], "bztin")
check(same_array(calls.logs, {"razi-protocol: removed mods: bztin"}), "Removing a watched mod is logged once")

calls = runtime()
removed = removed_mods.on_configuration_changed({mod_changes = {
	bztin = {old_version = "2.1.16", new_version = "2.1.17"},
}}, false)
check(#removed == 0 and #calls.prints == 0 and #calls.logs == 0, "Updating a watched mod is not reported")

calls = runtime()
removed = removed_mods.on_configuration_changed({mod_changes = {
	bztin = {old_version = nil, new_version = "2.1.16"},
}}, false)
check(#removed == 0 and #calls.prints == 0 and #calls.logs == 0, "Adding a watched mod is not reported")

calls = runtime()
removed = removed_mods.on_configuration_changed({mod_changes = {
	["unwatched-mod"] = {old_version = "1.0.0", new_version = nil},
}}, false)
check(#removed == 0 and #calls.prints == 0 and #calls.logs == 0, "Removing an unwatched mod is not reported")

calls = runtime()
removed = removed_mods.on_configuration_changed({mod_changes = {
	lignumis = {old_version = "2.12.4", new_version = nil},
	bztin = {old_version = "2.1.16", new_version = nil},
}}, false)
check(same_array(removed, {"bztin", "lignumis"}), "Multiple removed mods follow M.watched order")
check(#calls.prints == 1, "Multiple removed mods produce one chat message")
check_removal_message(calls.prints[1], "bztin, lignumis")
check(same_array(calls.logs, {"razi-protocol: removed mods: bztin, lignumis"}), "Multiple removed mods are logged once")

for _, name in ipairs({"LithiumBattery", "chemistry-tab"}) do
	calls = runtime()
	removed = removed_mods.on_configuration_changed({mod_changes = {
		[name] = {old_version = "1.0.0", new_version = nil},
	}}, false)
	check(same_array(removed, {name}), "Removing " .. name .. " is reported")
	check_removal_message(calls.prints[1], name)
	check(same_array(calls.logs, {"razi-protocol: removed mods: " .. name}), name .. " removal is logged")
end

calls = runtime()
removed = removed_mods.on_configuration_changed({mod_changes = {
	["Cerys-Moon-of-Fulgora"] = {old_version = "4.25.0", new_version = nil},
}}, false)
check(same_array(removed, {"Cerys-Moon-of-Fulgora"}), "Removing a current recommended mod with save content is reported")
check(#calls.prints == 1, "Removing a current recommended mod prints one message")
check_removal_message(calls.prints[1], "Cerys-Moon-of-Fulgora")

calls = runtime()
removed = removed_mods.on_configuration_changed({mod_changes = {
	["Cerys-Moon-of-Fulgora"] = {old_version = nil, new_version = "4.25.0"},
}}, false)
check(#removed == 0 and #calls.prints == 0, "A current recommended mod absent from the old save is not reported")

calls = runtime()
removed = removed_mods.on_configuration_changed({mod_changes = {
	bztin = {old_version = "2.1.16", new_version = nil},
}}, true)
check(same_array(removed, {"bztin"}), "The removed list is still returned when Nauvis resources change")
check(#calls.prints == 2, "A Nauvis change adds a second message")
check_removal_message(calls.prints[1], "bztin")
check(type(calls.prints[2]) == "table" and calls.prints[2][1] == "razi-removed-mods.nauvis-resources"
	and calls.prints[2][2] == nil, "The second message reports the Nauvis resource change")

calls = runtime()
removed = removed_mods.on_configuration_changed({mod_changes = {}}, true)
check(#removed == 0 and #calls.prints == 0 and #calls.logs == 0,
	"A Nauvis change alone does not print or log a removed-mod message")

local seen = {}
local previous
for _, name in ipairs(removed_mods.watched) do
	check(not seen[name], "M.watched contains no duplicate names")
	check(previous == nil or previous < name, "M.watched is sorted")
	seen[name] = true
	previous = name
end

for _, language in ipairs({"en", "ru"}) do
	local file = assert(io.open("locale/" .. language .. "/removed_mods.cfg", "r"))
	local source = file:read("*a")
	file:close()
	check(source:find("[razi-removed-mods]", 1, true) ~= nil, language .. " locale has the removed-mod section")
	check(source:find("removed=", 1, true) ~= nil, language .. " locale has the removed-mod message")
	check(source:find("nauvis-resources=", 1, true) ~= nil,
		language .. " locale has the Nauvis resource message")
end

print("test_removed_mods: ok")
