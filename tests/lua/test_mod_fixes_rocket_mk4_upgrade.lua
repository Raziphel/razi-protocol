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

local fix = require("prototypes.fixes.upgraded-rocket-turrets.mk4_upgrade")

local mk4 = {next_upgrade = "upgraded-rocket-mk1"}
local other = {next_upgrade = "another-turret"}
rawset(_G, "mods", {["upgraded-rocket-turrets"] = "1.0.0"})
rawset(_G, "data", {raw = { ["ammo-turret"] = {
	["upgraded-rocket-mk4"] = mk4,
	["another-turret"] = other,
}}})

fix.data_final_fixes()
check(mk4.next_upgrade == nil, "Mk4 no longer points back to Mk1")
check(other.next_upgrade == "another-turret", "other turret upgrades stay unchanged")
check(#logs == 1, "the changed upgrade is logged")

fix.data_final_fixes()
check(#logs == 1, "the fix is idempotent")

mk4.next_upgrade = "different-upgrade"
fix.data_final_fixes()
check(mk4.next_upgrade == "different-upgrade", "a different upgrade is left alone")
check(#logs == 1, "an unexpected value is not logged as a change")

rawset(_G, "mods", {})
mk4.next_upgrade = "upgraded-rocket-mk1"
fix.data_final_fixes()
check(mk4.next_upgrade == "upgraded-rocket-mk1", "without the mod nothing changes")

print("test_mod_fixes_rocket_mk4_upgrade: ok")
