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

local balance = require("prototypes.balance.ribbonia.beacon")

local ribbonia = {distribution_effectivity = 3}
local infused = {distribution_effectivity = 3}
local already_balanced = {distribution_effectivity = 2}
rawset(_G, "data", {raw = {beacon = {
	["ribbonia-beacon"] = ribbonia,
	["harene-infused-ribbonia-beacon"] = infused,
	["other-beacon"] = already_balanced,
}}})

balance.data_final_fixes()
check(ribbonia.distribution_effectivity == 2, "the Ribbonia beacon effectivity is reduced to 2")
check(infused.distribution_effectivity == 3, "the Harene-infused beacon is untouched")
check(already_balanced.distribution_effectivity == 2, "an already balanced beacon is untouched")
check(#logs == 1 and logs[1]:find("razi%-protocol:") ~= nil, "the change is logged")

balance.data_final_fixes()
check(#logs == 1, "running the balance twice does not log a second change")

rawset(_G, "data", {raw = {beacon = {}}})
balance.data_final_fixes()
rawset(_G, "data", {raw = {}})
balance.data_final_fixes()

print("test_balance_ribbonia_beacon: ok")
