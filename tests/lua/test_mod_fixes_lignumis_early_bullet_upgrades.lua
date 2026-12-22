---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- First K2SO bullet upgrades must remain researchable with Lignumis wood science.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
local fix = require("prototypes.fixes.lignumis.early_bullet_upgrades")
local physical = {
	unit = {ingredients = {{"wood-science-pack", 1}}},
	prerequisites = {"basic-gun-turret", "automation-science-pack"},
}
local speed = {
	unit = {ingredients = {{"wood-science-pack", 1}}},
	prerequisites = {"gun-turret", "automation-science-pack"},
}
rawset(_G, "mods", {lignumis = "2.13.3", ["Krastorio2-spaced-out"] = "2.0.19"})
rawset(_G, "data", {raw = {technology = {
	["physical-projectile-damage-1"] = physical,
	["weapon-shooting-speed-1"] = speed,
}}})

fix.data_final_fixes()
check(#physical.prerequisites == 1 and physical.prerequisites[1] == "basic-gun-turret",
	"The basic gun turret prerequisite should remain after removing automation science")
check(#speed.prerequisites == 1 and speed.prerequisites[1] == "gun-turret",
	"Shooting speed should lose only automation science")
local previous_log_count = #logs

local physical_two_packs = {
	unit = {ingredients = {{"wood-science-pack", 1}, {"automation-science-pack", 1}}},
	prerequisites = {"gun-turret", "automation-science-pack"},
}
local speed_only_automation = {
	unit = {ingredients = {{"wood-science-pack", 1}}},
	prerequisites = {"automation-science-pack"},
}
rawset(_G, "data", {raw = {technology = {
	["physical-projectile-damage-1"] = physical_two_packs,
	["weapon-shooting-speed-1"] = speed_only_automation,
}}})
fix.data_final_fixes()
check(#physical_two_packs.prerequisites == 2
	and physical_two_packs.prerequisites[1] == "gun-turret"
	and physical_two_packs.prerequisites[2] == "automation-science-pack"
	and #speed_only_automation.prerequisites == 1
	and speed_only_automation.prerequisites[1] == "automation-science-pack"
	and #logs == previous_log_count,
	"Two science packs and removing the last prerequisite should both leave the target technologies untouched")

rawset(_G, "mods", {["Krastorio2-spaced-out"] = "2.0.19"})
physical.prerequisites = {"basic-gun-turret", "automation-science-pack"}
data.raw.technology["physical-projectile-damage-1"] = physical
fix.data_final_fixes()
check(#physical.prerequisites == 2 and #logs == 2, "Nothing should change without Lignumis")

print("test_mod_fixes_lignumis_early_bullet_upgrades: ok")
