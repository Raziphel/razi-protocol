-- Nexus 1.4.1 owns the Paracelsin resource-key migration; Razi must not load its obsolete workaround.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local original_require = require
local requested_old_fix = false
function require(name)
	if name == "prototypes.fixes.Nexus.paracelsin_resources" then
		requested_old_fix = true
		error("obsolete Nexus Paracelsin workaround was required")
	end
	return original_require(name)
end

local loaded, load_error = pcall(function()
	original_require("prototypes.fixes.init")
end)
check(loaded, "the fixes list loads: " .. tostring(load_error))
check(not requested_old_fix, "the fixes list still loads the Nexus Paracelsin workaround")

local obsolete_file = io.open("prototypes/fixes/Nexus/paracelsin_resources.lua", "r")
check(obsolete_file == nil, "the obsolete Nexus Paracelsin workaround file still exists")
if obsolete_file then obsolete_file:close() end

print("test_nexus_paracelsin_fix_removed: ok")
