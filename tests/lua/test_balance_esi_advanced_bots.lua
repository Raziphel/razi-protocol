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
			["ei-cargo-bot"] = {
				max_payload_size = 100,
				speed = 0.01,
				max_energy = "5MJ",
			},
		},
		["construction-robot"] = {
			["ei-advanced-construction-bot"] = {
				max_payload_size = 3,
				speed = 0.16,
				max_energy = "50MJ",
			},
			["ei-construction-bot"] = {
				max_payload_size = 5,
				speed = 0.1,
				max_energy = "5MJ",
				energy_per_tick = "0.1kJ",
				energy_per_move = "10kJ",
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
local early_construction = raw["construction-robot"]["ei-construction-bot"]
check(early_construction.speed == 0.13889, "the early construction bot flies at 0.13889 speed")
check(early_construction.max_energy == "5MJ" and early_construction.energy_per_tick == "0.1kJ"
	and early_construction.energy_per_move == "10kJ", "the early construction bot keeps its battery and energy costs")
local cargo = raw["logistic-robot"]["ei-cargo-bot"]
check(cargo.speed == 0.01 and cargo.max_payload_size == 100, "the ESI cargo bot is unchanged")
check(#logs == 3, "each changed robot is logged once")
check(logs[1]:find("razi-protocol: ESI", 1, true) == 1 and logs[2]:find("razi-protocol: ESI", 1, true) == 1
	and logs[3]:find("razi-protocol: ESI", 1, true) == 1,
	"robot changes use the razi log prefix")

raw = prototypes()
raw["logistic-robot"]["ei-advanced-logistic-bot"].speed = 0.3
raw["construction-robot"]["ei-advanced-construction-bot"].max_energy = "75MJ"
run(true, raw)
logistic = raw["logistic-robot"]["ei-advanced-logistic-bot"]
construction = raw["construction-robot"]["ei-advanced-construction-bot"]
early_construction = raw["construction-robot"]["ei-construction-bot"]
check(logistic.max_payload_size == 8 and logistic.speed == 0.3,
	"a changed logistic speed is preserved while a matching payload size is updated")
check(construction.max_payload_size == 6 and construction.speed == 0.28 and construction.max_energy == "75MJ",
	"a changed construction energy value is preserved while matching fields are updated")
check(early_construction.speed == 0.13889 and early_construction.max_energy == "5MJ"
	and early_construction.energy_per_tick == "0.1kJ" and early_construction.energy_per_move == "10kJ",
	"the early construction bot only changes when its speed matches the source value")

raw = prototypes()
run(false, raw)
check(raw["logistic-robot"]["ei-advanced-logistic-bot"].max_payload_size == 5
	and raw["construction-robot"]["ei-advanced-construction-bot"].max_energy == "50MJ"
	and raw["construction-robot"]["ei-construction-bot"].speed == 0.1,
	"without ESI, robot prototypes stay unchanged")
check(#logs == 0, "without ESI, no changes are logged")

raw = { ["logistic-robot"] = {}, ["construction-robot"] = {} }
run(true, raw)
check(#logs == 0, "missing ESI robot prototypes are a no-op")

print("test_balance_esi_advanced_bots: ok")
