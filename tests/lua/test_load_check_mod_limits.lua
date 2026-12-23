-- The load checker counts autoplace controls and fails at 90% of the documented 255-id limit.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)
rawset(_G, "mods", {base = "2.1.25"})

local autoplace_controls = {}
for index = 1, 229 do
	autoplace_controls["control-" .. index] = {}
end
rawset(_G, "data", {raw = {
	["autoplace-control"] = autoplace_controls,
	["tile-effect"] = {},
	["trivial-smoke"] = {},
	["collision-layer"] = {},
	recipe = {},
	lab = {},
	["space-connection"] = {},
	planet = {},
	["space-location"] = {},
}})

package.path = "./tests/load/check-mod/?.lua;" .. package.path
package.loaded.invariants = {
	check = function() return {}, {}, {} end,
	active_script_researched = function() return {} end,
	asteroid_levels = function() end,
	exchanges = function() end,
	self_consumption = function() end,
	journal_order = function() end,
}
package.loaded.exceptions = {}
package.preload["__razi-protocol__/prototypes/world/systems/optional_worlds"] = function()
	return { final_technology = "end" }
end

local ok, err = pcall(dofile, "tests/load/check-mod/data-final-fixes.lua")
check(not ok and tostring(err):find("autoplace%-control: 229 of 255"),
	"229 autoplace controls must fail the 90% engine-limit threshold")
check(logs[1] and logs[1]:find("autoplace%-control 229 of 255"),
	"the load-check summary prints the autoplace-control count")

print("load check limits: ok")
