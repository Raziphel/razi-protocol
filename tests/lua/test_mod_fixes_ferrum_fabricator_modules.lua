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

local fix = require("prototypes.fixes.planet-ferrum.fabricator_modules")

local function setup(module_categories, allowed_module_categories)
	logs = {}
	local fabricator = {allowed_module_categories = allowed_module_categories}
	rawset(_G, "data", {raw = {
		["module-category"] = module_categories,
		["assembling-machine"] = { ["ferrum-fabricator"] = fabricator },
	}})
	return fabricator
end

local all_categories = {
	speed = {},
	productivity = {},
	efficiency = {},
	quality = {},
	["ferrum-fabricator-dock"] = {},
	["ai-speed"] = {},
	["kr-ai-core"] = {},
}

local fabricator = setup(all_categories, {
	"speed", "productivity", "efficiency", "quality", "bio-module", "ai-speed", "kr-ai-core",
	"ferrum-fabricator-dock", "ai-speed",
})
fix.data_final_fixes()
check(table.concat(fabricator.allowed_module_categories, ",") ==
	"speed,productivity,efficiency,quality,ferrum-fabricator-dock", "only existing base and dock categories remain")
check(#logs == 1 and logs[1]:find("razi%-protocol:") ~= nil, "the changed fabricator is logged")

fix.data_final_fixes()
check(#logs == 1, "running the fix twice does not log a second change")

fabricator = setup({speed = {}, productivity = {}, efficiency = {}, quality = {}}, {"kr-ai-core", "other"})
fix.data_final_fixes()
check(table.concat(fabricator.allowed_module_categories, ",") == "speed,productivity,efficiency,quality",
	"only categories present in data.raw are added")
check(#logs == 1, "kr-ai-core also identifies the Ferrum-written list")

local unchanged = {"speed", "quality", "custom"}
fabricator = setup(all_categories, unchanged)
fix.data_final_fixes()
check(fabricator.allowed_module_categories == unchanged, "a list without either marker is untouched")
check(#logs == 0, "an unmarked list is not logged")

rawset(_G, "data", {raw = { ["module-category"] = all_categories, ["assembling-machine"] = {} }})
fix.data_final_fixes()
rawset(_G, "data", {raw = { ["assembling-machine"] = { ["ferrum-fabricator"] = {} } }})
fix.data_final_fixes()

print("test_mod_fixes_ferrum_fabricator_modules: ok")
