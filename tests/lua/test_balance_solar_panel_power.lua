package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local balance = require("prototypes.balance.common.solar_panel_power")

local beryllium = {production = "250kW"}
local tiny_beryllium = {production = "9.75kW"}
local el_solar = {production = "80kW"}
local base = {production = "100kW"}
rawset(_G, "data", {raw = { ["solar-panel"] = {
	["beryllium-solar-panel"] = beryllium,
	["tiny-beryllium-solar-panel"] = tiny_beryllium,
	el_solar = el_solar,
	["solar-panel"] = base,
}}})

balance.data_final_fixes()
check(beryllium.production == "300kW", "the beryllium solar panel produces 300 kW")
check(tiny_beryllium.production == "11.7kW", "the tiny beryllium solar panel produces 11.7 kW")
check(el_solar.production == "120kW", "the 248k solar panel produces 120 kW")
check(base.production == "100kW", "the base solar panel stays at 100 kW")
check(#logs == 3, "all three changed panels are logged")
check(logs[1] == "razi-protocol: beryllium-solar-panel production changed from 250kW to 300kW", "the beryllium change is logged")
check(logs[2] == "razi-protocol: tiny-beryllium-solar-panel production changed from 9.75kW to 11.7kW", "the tiny change is logged")
check(logs[3] == "razi-protocol: el_solar production changed from 80kW to 120kW", "the 248k change is logged")

balance.data_final_fixes()
check(beryllium.production == "300kW", "the beryllium solar panel stays at 300 kW on a second pass")
check(tiny_beryllium.production == "11.7kW", "the tiny beryllium solar panel stays at 11.7 kW on a second pass")
check(el_solar.production == "120kW", "the 248k solar panel stays at 120 kW on a second pass")
check(#logs == 3, "a second pass does not log another change")

local high_setting = {production = "100kW"}
rawset(_G, "data", {raw = { ["solar-panel"] = {el_solar = high_setting} }})
balance.data_final_fixes()
check(high_setting.production == "120kW", "the 100 kW 248k setting becomes 120 kW")
check(#logs == 4, "the 100 kW setting adds one log entry")
check(logs[4] == "razi-protocol: el_solar production changed from 100kW to 120kW", "the 100 kW setting change is logged")

local overhaul_setting = {production = "160kW"}
rawset(_G, "data", {raw = { ["solar-panel"] = {el_solar = overhaul_setting} }})
balance.data_final_fixes()
check(overhaul_setting.production == "160kW", "the 160 kW setting stays unchanged")
check(#logs == 4, "the 160 kW setting does not add a log entry")

local overhaul_mode = {production = "220kW"}
rawset(_G, "data", {raw = { ["solar-panel"] = {el_solar = overhaul_mode} }})
balance.data_final_fixes()
check(overhaul_mode.production == "220kW", "the 220 kW overhaul value stays unchanged")
check(#logs == 4, "the 220 kW overhaul value does not add a log entry")

local stronger_beryllium = {production = "400kW"}
rawset(_G, "data", {raw = { ["solar-panel"] = { ["beryllium-solar-panel"] = stronger_beryllium } }})
balance.data_final_fixes()
check(stronger_beryllium.production == "400kW", "a beryllium panel with another value stays unchanged")
check(#logs == 4, "the stronger beryllium panel does not add a log entry")

rawset(_G, "data", {raw = { ["solar-panel"] = {} }})
balance.data_final_fixes()
rawset(_G, "data", {raw = {}})
balance.data_final_fixes()

print("test_balance_solar_panel_power: ok")
