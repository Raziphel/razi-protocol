---@diagnostic disable: missing-fields, inject-field
-- The full Promethium belt family follows the 120/s target only at LithiumBattery's default speed.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local balance = require("prototypes.compatibility.common.promethium_belt_speed")

local function world(speed_setting, options)
	options = options or {}
	logs = {}
	rawset(_G, "mods", options.no_mod and {} or {
		LithiumBattery = "8.2.3",
		["biological-machines-promethium-belts"] = "1.0.1",
	})
	rawset(_G, "settings", {startup = { ["ao-hea-belt-speed"] = {value = speed_setting} }})
	local raw = {
		["transport-belt"] = {
			["promethium-transport-belt"] = {name = "promethium-transport-belt", speed = 0.15625},
			["bioluminescent-promethium-transport-belt"] = {
				name = "bioluminescent-promethium-transport-belt", speed = 0.25,
				related_underground_belt = "promethium-underground-belt",
			},
		},
		["underground-belt"] = {
			["promethium-underground-belt"] = {name = "promethium-underground-belt", speed = 0.15625},
		},
		splitter = {
			["promethium-splitter"] = {name = "promethium-splitter", speed = 0.15625},
		},
		["loader-1x1"] = {
			["aai-promethium-loader"] = {name = "aai-promethium-loader", speed = 0.25},
		},
	}
	rawset(_G, "data", {raw = raw})
	return raw
end

local raw = world("75/s")
balance.data_final_fixes()
local family_speed = raw["transport-belt"]["promethium-transport-belt"].speed
check(family_speed == 0.25, "the LithiumBattery default belt reaches 120 items per second")
for _, member in ipairs({
	raw["underground-belt"]["promethium-underground-belt"],
	raw.splitter["promethium-splitter"],
	raw["loader-1x1"]["aai-promethium-loader"],
	raw["transport-belt"]["bioluminescent-promethium-transport-belt"],
}) do
	check(member.speed == family_speed, member.name .. " matches the Promethium belt speed")
end
check(raw["transport-belt"]["bioluminescent-promethium-transport-belt"].related_underground_belt
	== "promethium-underground-belt", "the Tenebris belt keeps its linked underground belt")
check(#logs == 3, "only the three LithiumBattery-overwritten belts change")
balance.data_final_fixes()
check(#logs == 3, "a second pass changes nothing")

raw = world("90/s")
balance.data_final_fixes()
check(raw["transport-belt"]["promethium-transport-belt"].speed == 0.15625
	and raw["underground-belt"]["promethium-underground-belt"].speed == 0.15625
	and raw.splitter["promethium-splitter"].speed == 0.15625 and #logs == 0,
	"a player-selected LithiumBattery speed is left untouched")

raw = world("75/s", {no_mod = true})
balance.data_final_fixes()
check(raw["transport-belt"]["promethium-transport-belt"].speed == 0.15625 and #logs == 0,
	"without the optional mods nothing changes")

print("test_balance_promethium_belt_speed: ok")
