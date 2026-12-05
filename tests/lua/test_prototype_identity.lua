---@diagnostic disable: missing-fields, inject-field
-- Long Stack Inserter's E.A.R.S. copy receives the same Razi speed adjustment as the original.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local identity = require("prototypes.balance.common.prototype_identity")

local original = {name = "long-stack-inserter", rotation_speed = 0.03, extension_speed = 0.1}
local copy = {name = "harene-infused-long-stack-inserter", rotation_speed = 0.03, extension_speed = 0.1}
rawset(_G, "mods", {long_stack_inserter = "1.1.1"})
rawset(_G, "data", {raw = {inserter = {
	[original.name] = original,
	[copy.name] = copy,
}}})

identity.data_final_fixes()
check(math.abs(original.rotation_speed - 0.0285) < 1e-9 and math.abs(original.extension_speed - 0.12) < 1e-9,
	"the original long stack inserter keeps its Razi speed adjustment")
check(math.abs(copy.rotation_speed - original.rotation_speed) < 1e-9
	and math.abs(copy.extension_speed - original.extension_speed) < 1e-9,
	"the E.A.R.S. copy receives the same Razi speed adjustment")
check(#logs == 2 and logs[1]:find("^razi%-protocol: ") and logs[2]:find("^razi%-protocol: "),
	"each changed prototype is logged")

rawset(_G, "mods", {})
rawset(_G, "data", {raw = {inserter = {}}})
logs = {}
identity.data_final_fixes()
check(#logs == 0, "without the optional mod nothing changes")

print("test_prototype_identity: ok")
