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

local fix = require("prototypes.fixes.biological-machines-planet-balack.beacon_modules")

local function has(list, value)
	for _, entry in ipairs(list or {}) do
		if entry == value then
			return true
		end
	end
	return false
end

local function same_list(left, right)
	if #left ~= #right then
		return false
	end
	for index, value in ipairs(left) do
		if value ~= right[index] then
			return false
		end
	end
	return true
end

local function setup(biobeacon_effects, include_bm_ai)
	logs = {}
	local beacon_categories = include_bm_ai == false and {"speed", "productivity"}
		or {"speed", "bm-ai", "productivity"}
	local biobeacon_categories = include_bm_ai == false and {"speed", "productivity"}
		or {"speed", "bm-ai", "productivity", "bm-ai"}
	local other_beacon_categories = include_bm_ai == false and {"efficiency"}
		or {"bm-ai", "efficiency"}
	local beacons = {
		beacon = {allowed_module_categories = beacon_categories},
		biobeacon = {allowed_module_categories = biobeacon_categories, allowed_effects = biobeacon_effects},
		["other-beacon"] = {allowed_module_categories = other_beacon_categories},
	}
	beacons.beacon.allowed_effects = {"consumption", "speed", "pollution"}
	rawset(_G, "data", {raw = {beacon = beacons}})
	return beacons, biobeacon_categories
end

local beacons, biobeacon_categories = setup({"speed", "productivity", "quality", "consumption"})
fix.data_final_fixes()
for name, beacon in pairs(beacons) do
	check(not has(beacon.allowed_module_categories, "bm-ai"), name .. " no longer accepts bm-ai")
end
check(same_list(biobeacon_categories, {"speed", "productivity"}), "other biobeacon categories stay in their order")
check(same_list(beacons.biobeacon.allowed_effects, {"speed", "quality", "consumption"}),
	"biobeacon keeps its effects except productivity")
check(not has(beacons.biobeacon.allowed_effects, "productivity"), "biobeacon no longer accepts productivity")
check(#logs == 4, "each changed beacon and the biobeacon effects change are logged")
check(logs[4] == "razi-protocol: removed productivity from biobeacon allowed_effects",
	"biobeacon productivity removal is logged")

fix.data_final_fixes()
check(#logs == 4, "running the fix twice does not log a second change")

beacons = setup({"speed", "quality", "consumption"}, false)
fix.data_final_fixes()
check(same_list(beacons.biobeacon.allowed_effects, {"speed", "quality", "consumption"}),
	"biobeacon effects without productivity are left alone")
check(#logs == 0, "unchanged beacon lists and effects are not logged")

rawset(_G, "data", {raw = {beacon = {}}})
fix.data_final_fixes()
rawset(_G, "data", {raw = {}})
fix.data_final_fixes()

print("test_mod_fixes_balack_beacon_modules: ok")
