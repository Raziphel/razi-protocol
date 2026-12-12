package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local bots = require("prototypes.balance.exotic-space-industries-razi.advanced_bots")
local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local function prototypes()
	return {
		["logistic-robot"] = {
			["ei-advanced-logistic-bot"] = {
				max_payload_size = 5,
				speed = 0.24,
				max_energy = "200MJ",
			},
		},
		["construction-robot"] = {
			["ei-advanced-construction-bot"] = {
				max_payload_size = 3,
				speed = 0.16,
				max_energy = "50MJ",
			},
		},
	}
end

local function run(with_esi, raw)
	logs = {}
	rawset(_G, "mods", with_esi and { ["exotic-space-industries-razi"] = "1.1.4" } or {})
	rawset(_G, "data", {raw = raw})
	bots.data_final_fixes()
	return raw
end

local raw = run(true, prototypes())
local logistic = raw["logistic-robot"]["ei-advanced-logistic-bot"]
check(logistic.max_payload_size == 8, "the advanced logistic bot carries eight items")
check(logistic.speed == 0.28, "the advanced logistic bot flies at 0.28 speed")
check(logistic.max_energy == "200MJ", "the advanced logistic bot keeps its 200 MJ energy reserve")
local construction = raw["construction-robot"]["ei-advanced-construction-bot"]
check(construction.max_payload_size == 6, "the advanced construction bot carries six items")
check(construction.speed == 0.28, "the advanced construction bot flies at 0.28 speed")
check(construction.max_energy == "100MJ", "the advanced construction bot has a 100 MJ energy reserve")
check(#logs == 2, "each changed robot is logged once")
check(logs[1]:find("razi-protocol: ESI", 1, true) == 1 and logs[2]:find("razi-protocol: ESI", 1, true) == 1,
	"robot changes use the razi log prefix")

raw = prototypes()
raw["logistic-robot"]["ei-advanced-logistic-bot"].speed = 0.3
raw["construction-robot"]["ei-advanced-construction-bot"].max_energy = "75MJ"
run(true, raw)
logistic = raw["logistic-robot"]["ei-advanced-logistic-bot"]
construction = raw["construction-robot"]["ei-advanced-construction-bot"]
check(logistic.max_payload_size == 8 and logistic.speed == 0.3,
	"a changed logistic speed is preserved while a matching payload size is updated")
check(construction.max_payload_size == 6 and construction.speed == 0.28 and construction.max_energy == "75MJ",
	"a changed construction energy value is preserved while matching fields are updated")

raw = prototypes()
run(false, raw)
check(raw["logistic-robot"]["ei-advanced-logistic-bot"].max_payload_size == 5
	and raw["construction-robot"]["ei-advanced-construction-bot"].max_energy == "50MJ",
	"without ESI, robot prototypes stay unchanged")
check(#logs == 0, "without ESI, no changes are logged")

raw = { ["logistic-robot"] = {}, ["construction-robot"] = {} }
run(true, raw)
check(#logs == 0, "missing ESI robot prototypes are a no-op")

print("test_balance_esi_advanced_bots: ok")
