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

local balance = require("prototypes.balance.planetaris-arig.solar_power")

local advanced = {production = "120kW"}
local supported = {production = "120kW"}
local tiny = {production = "120kW"}
local already_balanced = {production = "350kW"}
rawset(_G, "data", {raw = { ["solar-panel"] = {
	["planetaris-advanced-solar-panel"] = advanced,
	["planetaris-supported-solar-panel"] = supported,
	["planetaris-tiny-solar-panel"] = tiny,
	["other-solar-panel"] = already_balanced,
}}})

balance.data_final_fixes()
check(advanced.production == "350kW", "the advanced solar panel produces 350 kW")
check(supported.production == "350kW", "the supported solar panel produces 350 kW")
check(tiny.production == "120kW", "tiny variants are untouched")
check(already_balanced.production == "350kW", "a panel with a different value is untouched")
check(#logs == 2, "both changed panels are logged")

balance.data_final_fixes()
check(#logs == 2, "running the balance twice does not log a second change")

rawset(_G, "data", {raw = { ["solar-panel"] = {} }})
balance.data_final_fixes()
rawset(_G, "data", {raw = {}})
balance.data_final_fixes()

print("test_balance_arig_solar_power: ok")
