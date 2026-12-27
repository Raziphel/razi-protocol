---@diagnostic disable: missing-fields
-- The cooling of hot fluoroketone takes no productivity (prototypes/balance/common/fluoroketone_cooling.lua), on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_balance_fluoroketone_cooling.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")
local fix = require("prototypes.balance.common.fluoroketone_cooling")

local names = { "fluoroketone-cooling", "simple-fluoroketone-cooling", "advanced-fluoroketone-cooling" }

local function fixture()
	local recipes = {}
	for _, name in ipairs(names) do
		recipes[name] = {
			allow_productivity = false,
			ingredients = { { type = "fluid", name = "fluoroketone-hot", amount = 100 } },
			results = { { type = "fluid", name = "fluoroketone-cold", amount = 100 } },
		}
	end
	return recipes
end

local raw = support.install(fixture())
fix.data_final_fixes()
for _, name in ipairs(names) do
	check(raw.recipe[name].maximum_productivity == 0, name .. " takes no productivity")
	check(support.logged("razi-protocol: " .. name .. " takes no productivity") == 1, name .. " logs its change once")
end
fix.data_final_fixes()
check(#support.logs == #names, "A second pass changes nothing")

-- No recipe: quiet.
support.install({})
fix.data_final_fixes()
check(#support.logs == 0, "No recipe, no change")

-- Through the level: open leaves the recipes as they are, closed and strict cap them.
support.gate(loops, fixture, function(data_raw)
	for _, name in ipairs(names) do
		if data_raw.recipe[name].maximum_productivity ~= 0 then
			return false
		end
	end
	return true
end)

print("test_balance_fluoroketone_cooling: ok")
