package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function run_data(map_settings)
	local extended = {}
	local raw = {}
	if map_settings ~= nil then
		raw["map-settings"] = { ["map-settings"] = map_settings }
	end

	rawset(_G, "data", {
		raw = raw,
		extend = function(_, prototypes)
			for _, prototype in ipairs(prototypes) do
				extended[prototype.name] = prototype
			end
		end,
	})
	package.loaded["prototypes.difficulty.save_settings"] = nil
	require("prototypes.difficulty.save_settings").data_final_fixes()
	return extended["razi-difficulty"]
end

local entry = run_data({ difficulty_settings = {
	spoil_time_modifier = 0.65,
	technology_price_multiplier = 2,
} })
check(entry and entry.type == "mod-data", "Difficulty settings must be stored in mod-data")
check(entry.data.spoil_time_modifier == 0.65, "The save prototype must keep the spoilage modifier")
check(entry.data.technology_price_multiplier == 2, "The save prototype must keep the research price multiplier")

entry = run_data(nil)
check(entry.data.spoil_time_modifier == 1 and entry.data.technology_price_multiplier == 1,
	"Missing map settings must use default multipliers")

entry = run_data({ difficulty_settings = { spoil_time_modifier = 0.65 } })
check(entry.data.spoil_time_modifier == 0.65 and entry.data.technology_price_multiplier == 1,
	"A missing research price multiplier must default to one")

local module = require("scripts.difficulty.save_settings")

rawset(_G, "storage", {})
rawset(_G, "prototypes", { mod_data = { ["razi-difficulty"] = {
	data = { spoil_time_modifier = 0.65 },
} } })
rawset(_G, "game", { difficulty_settings = { spoil_time_modifier = 0.65 } })
module.on_init()
check(storage.razi_spoil_time_modifier_applied == 0.65,
	"A new map must record the spoilage value selected by razi")
check(storage.razi_spoil_time_modifier_last_configured == 0.65,
	"A new map must record the selected value for future spoilage notices")

local function run_runtime(saved_spoil, saved_price, old_version, include_fork, original, applied_spoil, last_configured,
			razi_old_version, selected_spoil)
	local logs = {}
	local printed = {}
	local saved_storage = {}
	if applied_spoil ~= nil then
		saved_storage.razi_spoil_time_modifier_applied = applied_spoil
	end
	if last_configured ~= nil then
		saved_storage.razi_spoil_time_modifier_last_configured = last_configured
	end
	rawset(_G, "storage", saved_storage)
	rawset(_G, "prototypes", {
		mod_data = {
			["razi-difficulty"] = {
				data = { spoil_time_modifier = selected_spoil or 0.65, technology_price_multiplier = 2 },
			},
		},
	})
	rawset(_G, "game", {
		difficulty_settings = {
			spoil_time_modifier = saved_spoil,
			technology_price_multiplier = saved_price,
		},
		print = function(message)
			printed[#printed + 1] = message
		end,
	})
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)

	local mod_changes = {}
	if include_fork then
		mod_changes["exotic-space-industries-razi"] = { old_version = old_version }
	end
	if razi_old_version then
		mod_changes["razi-protocol"] = { old_version = razi_old_version }
	end
	mod_changes["exotic-space-industries"] = original
	module.on_configuration_changed({ mod_changes = mod_changes })
	return game.difficulty_settings, logs, printed, storage
end

local saved, logs, printed = run_runtime(1, 2, nil, false)
check(saved.spoil_time_modifier == 0.65 and storage.razi_spoil_time_modifier_applied == 0.65
	and storage.razi_spoil_time_modifier_last_configured == 0.65,
	"An old save without a Razi marker and with the default modifier must take the selected value")
check(#logs == 1 and logs[1]:find("spoil time modifier 1 -> 0.65 (save without Razi marker)", 1, true),
	"The first spoilage update for an old save must be logged as a save without a Razi marker")
check(#printed == 1 and printed[1][1] == "razi-difficulty.spoil-time-set" and printed[1][2] == 0.65,
	"The selected spoilage modifier must be announced once for an old save")
module.on_configuration_changed({ mod_changes = {} })
check(#printed == 1, "An unchanged configuration must not repeat the spoilage notice")
prototypes.mod_data["razi-difficulty"].data.spoil_time_modifier = 0.82
module.on_configuration_changed({ mod_changes = {} })
check(saved.spoil_time_modifier == 0.82 and storage.razi_spoil_time_modifier_applied == 0.82,
	"After the first update, the old save must follow the next selected value")
check(#logs == 2 and logs[2]:find("spoil time modifier 0.65 -> 0.82", 1, true) and #printed == 1,
	"A later level change must use the normal owned-value rule without another notice")
module.on_configuration_changed({ mod_changes = {} })
check(#logs == 2 and #printed == 1, "A repeated configuration at the second value must do nothing")

saved, logs, printed, storage = run_runtime(2, 2, nil, false)
check(saved.spoil_time_modifier == 2 and #logs == 0
	and storage.razi_spoil_time_modifier_applied == nil,
	"A custom value in a legacy save must stay unclaimed and untouched")
check(storage.razi_spoil_time_modifier_last_configured == 0.65,
	"A custom legacy value must still record the configuration that was checked")
check(#printed == 1 and printed[1][1] == "razi-difficulty.spoil-time-kept"
	and printed[1][2] == "2" and printed[1][3] == 0.65,
	"A custom legacy value must keep its spoil-time notice")

local new_map_logs, new_map_printed = {}, {}
rawset(_G, "storage", {})
rawset(_G, "prototypes", { mod_data = { ["razi-difficulty"] = { data = { spoil_time_modifier = 0.82 } } } })
rawset(_G, "game", {
	difficulty_settings = { spoil_time_modifier = 1 },
	print = function(message) new_map_printed[#new_map_printed + 1] = message end,
})
rawset(_G, "log", function(message) new_map_logs[#new_map_logs + 1] = message end)
module.on_init()
check(storage.razi_spoil_time_modifier_last_configured == 0.82
	and storage.razi_spoil_time_modifier_applied == nil,
	"A new map must mark its configured value without claiming a custom value")
prototypes.mod_data["razi-difficulty"].data.spoil_time_modifier = 0.65
module.on_configuration_changed({ mod_changes = {} })
check(game.difficulty_settings.spoil_time_modifier == 1 and #new_map_logs == 0,
	"A new map with its own marker must not be treated as an unmarked old save")
check(#new_map_printed == 1 and new_map_printed[1][1] == "razi-difficulty.spoil-time-kept",
	"A new map's custom spoilage modifier must remain a player choice")

saved, logs, printed, storage = run_runtime(0.82, 2, nil, false, nil, nil, nil, "3.6.1")
check(saved.spoil_time_modifier == 0.82 and storage.razi_spoil_time_modifier_applied == 0.65,
	"A custom value in a save last configured by Razi 3.4.0-3.6.1 must remain untouched")
check(#logs == 0 and #printed == 1 and printed[1][1] == "razi-difficulty.spoil-time-kept"
	and printed[1][2] == "0.82" and printed[1][3] == 0.65,
	"A custom legacy value must be reported as kept after an update")

saved, logs, printed, storage = run_runtime(10, 2, nil, false, nil, nil, nil, "3.6.1", 1)
check(saved.spoil_time_modifier == 10 and storage.razi_spoil_time_modifier_applied == 1,
	"A tenfold custom value in a legacy save must remain untouched")
check(#logs == 0 and #printed == 1 and printed[1][1] == "razi-difficulty.spoil-time-kept"
	and printed[1][2] == "10" and printed[1][3] == 1,
	"A tenfold custom legacy value must be reported as kept")

saved, logs, printed, storage = run_runtime(0.65, 2, nil, false, nil, nil, nil, "3.6.1", 0.82)
check(saved.spoil_time_modifier == 0.65 and storage.razi_spoil_time_modifier_applied == 0.82,
	"A legacy value must remain untouched when the selected level changes in the same update")
check(#logs == 0 and #printed == 1 and printed[1][1] == "razi-difficulty.spoil-time-kept"
	and printed[1][2] == "0.65" and printed[1][3] == 0.82,
	"A legacy value from the previous level must be reported as kept")

saved, logs, printed, storage = run_runtime(0.65, 2, nil, false, nil, nil, nil, "3.6.1")
check(saved.spoil_time_modifier == 0.65 and storage.razi_spoil_time_modifier_applied == 0.65
	and #logs == 0 and #printed == 0,
	"A legacy value equal to the selected level must be marked as razi-applied")
prototypes.mod_data["razi-difficulty"].data.spoil_time_modifier = 0.82
module.on_configuration_changed({ mod_changes = {} })
check(saved.spoil_time_modifier == 0.82 and storage.razi_spoil_time_modifier_applied == 0.82,
	"A marked legacy value must follow the next selected level")

saved, logs, _, storage = run_runtime(0.82, 2, nil, false, nil, 0.82)
check(saved.spoil_time_modifier == 0.65,
	"A save may follow a new difficulty value when it still matches razi's prior write")
check(#logs == 1 and logs[1]:find("spoil time modifier 0.82 -> 0.65", 1, true),
	"A changed spoilage modifier must be logged once")
check(storage.razi_spoil_time_modifier_applied == 0.65,
	"The applied marker must follow razi's own write")

saved, logs, printed = run_runtime(0.65, 2, nil, false, nil, 0.65)
check(saved.spoil_time_modifier == 0.65 and #logs == 0,
	"A matching spoilage modifier must not be rewritten or logged")
check(#printed == 0, "A matching spoilage modifier must not print a price message")

saved, logs, _, storage = run_runtime(2, 2, nil, false, nil, 0.65)
check(saved.spoil_time_modifier == 2 and #logs == 0
	and storage.razi_spoil_time_modifier_applied == 0.65,
	"A player value that differs from razi's last write must remain untouched")

for _, old_version in ipairs({ "1.1.0", "1.1.1" }) do
	saved, logs, printed = run_runtime(0.65, 1, old_version, true)
	check(saved.technology_price_multiplier == 1 and #logs == 0 and #printed == 0,
		"The fork " .. old_version .. " must keep the saved research price")
end

saved, logs, printed = run_runtime(0.65, 1, "1.0.3", true)
check(saved.technology_price_multiplier == 2, "An older fork must restore the research price")
check(#logs == 1 and logs[1]:find("technology price multiplier 1 -> 2", 1, true),
	"A restored research price must be logged once")
check(#printed == 1 and printed[1][1] == "razi-difficulty.price-restored" and printed[1][2] == 2,
	"A restored research price must be announced in chat")

saved, logs, printed = run_runtime(0.65, 1, nil, true, { old_version = "3.0.0" })
check(saved.technology_price_multiplier == 2 and #printed == 1,
	"A fork that replaces the original must restore the research price")
check(#logs == 1, "A fork that replaces the original must log the restored research price")

saved, logs, printed = run_runtime(0.65, 1, nil, true)
check(saved.technology_price_multiplier == 1 and #logs == 0 and #printed == 0,
	"A fork added to a save without the original resets nothing, so the price stays")

saved, logs, printed = run_runtime(0.65, 1, nil, true, { old_version = "2.9.0", new_version = "3.0.0" })
check(saved.technology_price_multiplier == 1 and #logs == 0 and #printed == 0,
	"An original that stays in the save is not taken over, so the price stays")

-- The reset leaves exactly 1; another price was chosen by the player.
for _, case in ipairs({ { "1.0.3" }, { nil, { old_version = "3.0.0" } } }) do
	saved, logs, printed = run_runtime(0.65, 4, case[1], true, case[2])
	check(saved.technology_price_multiplier == 4 and #logs == 0 and #printed == 0,
		"A price that the fork did not reset must stay")
end

saved, logs, printed = run_runtime(0.65, 1, "1.0.3", false)
check(saved.technology_price_multiplier == 1 and #printed == 0,
	"Without the fork in the configuration change, the saved research price must stay")
check(#logs == 0, "Without the fork in the configuration change, the research price must not be logged")

rawset(_G, "prototypes", { mod_data = {} })
local called = false
rawset(_G, "game", { difficulty_settings = {}, print = function() called = true end })
rawset(_G, "log", function() called = true end)
module.on_configuration_changed({ mod_changes = {} })
check(not called, "Missing difficulty mod-data must leave the save alone")

local file = assert(io.open("scripts/events/lifecycle.lua", "r"))
local source = file:read("*a")
file:close()
check(source:find('require("scripts.difficulty.save_settings")', 1, true),
	"The lifecycle must load the save settings module")
check(source:find("difficulty_save_settings.on_configuration_changed(event)", 1, true),
	"The configuration change handler must call the save settings module")
check(source:find("events:on_init(difficulty_save_settings.on_init)", 1, true),
	"New maps must record the spoilage modifier selected by razi")

for _, language in ipairs({ "en", "ru" }) do
	file = assert(io.open("locale/" .. language .. "/map_preset.cfg", "r"))
	source = file:read("*a")
	file:close()
	check(source:find("[razi-difficulty]\nprice-restored=", 1, true),
		language .. " must have the restored research price message")
	check(source:find("spoil-time-kept=", 1, true),
		language .. " must have the unchanged spoilage modifier message")
	check(source:find("spoil-time-set=", 1, true),
		language .. " must have the old-save spoilage modifier message")
end

print("test_difficulty_save_settings: ok")
