---@diagnostic disable: missing-fields
-- Settings of other mods that Razi only gives another default: a saved choice of the player still wins.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local expected = {["kr-realistic-weapons-auto-aim"] = true, ["real-smoke-events"] = false}

local settings = {["kr-realistic-weapons"] = {default_value = true}}
for name, value in pairs(expected) do
	settings[name] = {default_value = not value}
end
rawset(_G, "mods", {})
rawset(_G, "data", {raw = {["bool-setting"] = settings}})

local pinned = require("prototypes.compatibility.common.pinned_foreign_settings")
pinned.settings_final_fixes()

for name, value in pairs(expected) do
	check(settings[name].default_value == value, name .. " has the default of Razi")
	check(settings[name].forced_value == nil and not settings[name].hidden, name .. " stays a choice of the player")
end
check(settings["kr-realistic-weapons"].default_value == true, "realistic weapons stay on")

rawset(_G, "data", {raw = {}})
pinned.settings_final_fixes()

print("test_default_foreign_settings: ok")
