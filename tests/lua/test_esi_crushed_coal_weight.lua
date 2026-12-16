---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local check = function(ok, message)
	if not ok then
		error(message, 2)
	end
end

local fix = require("prototypes.balance.exotic-space-industries-razi.crushed_coal_weight")
local logs = {}
rawset(_G, "kg", 1000)
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local function world(runtime_pairs, weight, include_item, include_mod_data)
	logs = {}
	local raw = {item = {}}
	if include_item ~= false then
		raw.item["ei-crushed-coal"] = {type = "item", name = "ei-crushed-coal", weight = weight}
	end
	if include_mod_data ~= false then
		raw["mod-data"] = { ["razi-merges"] = {type = "mod-data", name = "razi-merges",
			data = {runtime_pairs = runtime_pairs or {}}} }
	end
	rawset(_G, "data", {raw = raw})
	return raw
end

local raw = world({{from = "fi_crushed_coal", to = "ei-crushed-coal"}})
fix.data_final_fixes()
check(raw.item["ei-crushed-coal"].weight == 2000, "The ESI coal keeps the 2 kg weight of merged 248k coal")
check(#logs == 1 and logs[1]:find("weight = 2 kg", 1, true), "The ESI coal weight change is logged")

raw = world({{from = "ei-crushed-coal", to = "crushed-coal"}})
fix.data_final_fixes()
check(raw.item["ei-crushed-coal"].weight == nil and #logs == 0,
	"A merge into Crushing Industry coal leaves the ESI weight alone")
raw = world({{from = "fi_crushed_coal", to = "ei-crushed-coal"}}, 10000)
fix.data_final_fixes()
check(raw.item["ei-crushed-coal"].weight == 10000 and #logs == 0,
	"An explicit ESI coal weight is preserved")
raw = world({{from = "fi_crushed_coal", to = "ei-crushed-coal"}}, nil, true, false)
fix.data_final_fixes()
check(raw.item["ei-crushed-coal"].weight == nil and #logs == 0, "Missing merge mod-data is a no-op")
raw = world({{from = "fi_crushed_coal", to = "ei-crushed-coal"}}, nil, false)
fix.data_final_fixes()
check(raw.item["ei-crushed-coal"] == nil and #logs == 0, "Missing ESI coal is a no-op")

print("test_esi_crushed_coal_weight: ok")
