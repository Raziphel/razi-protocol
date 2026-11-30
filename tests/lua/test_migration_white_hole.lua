---@diagnostic disable: missing-fields, lowercase-global, inject-field
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local migration = require("scripts.migration.white_hole_disable")

-- Existing forces with 248k-Redux lose enabled white-hole cycle recipes while gr_white stays intact.
local player_recipes = {
	["gr_white_hole_cycle_iron-plate_recipe"] = { enabled = true },
	["gr_white_hole_cycle_copper-plate_recipe"] = { enabled = false },
	["gr_white"] = { enabled = true },
}
local ally_recipes = {
	["gr_white_hole_cycle_steel-plate_recipe"] = { enabled = true },
}
rawset(_G, "script", { active_mods = { ["248k-Redux"] = "2.1.51" } })
rawset(_G, "game", {
	forces = {
		player = { recipes = player_recipes },
		ally = { recipes = ally_recipes },
	},
})
logs = {}
local disabled = migration.run()
check(disabled == 2, "expected 2 disabled recipes across forces, got " .. tostring(disabled))
check(player_recipes["gr_white_hole_cycle_iron-plate_recipe"].enabled == false, "player cycle recipe must be disabled")
check(ally_recipes["gr_white_hole_cycle_steel-plate_recipe"].enabled == false, "ally cycle recipe must be disabled")
check(player_recipes["gr_white"].enabled == true, "gr_white must remain enabled")
check(#logs == 1, "one summary log line must be written")

-- Running a second time is a no-op and does not log.
logs = {}
check(migration.run() == 0 and #logs == 0, "second run must do nothing and stay silent")

-- Without 248k-Redux active, nothing is touched.
player_recipes["gr_white_hole_cycle_iron-plate_recipe"].enabled = true
rawset(_G, "script", { active_mods = {} })
logs = {}
check(migration.run() == 0 and player_recipes["gr_white_hole_cycle_iron-plate_recipe"].enabled == true and #logs == 0,
	"without 248k-Redux the migration must do nothing")

print("test_migration_white_hole: ok")
