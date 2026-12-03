---@diagnostic disable: missing-fields
-- BZ Carbon's synthetic diamond recipe loses productivity on closed resource loops.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["synthetic-diamond"] = {
			ingredients = { { type = "item", name = "graphite", amount = 20 } },
			results = { { type = "item", name = "diamond", amount = 1 } },
			allow_productivity = true,
		},
	}
end

support.gate(loops, fixture, function(raw)
	return raw.recipe["synthetic-diamond"].maximum_productivity == 0
end)

support.level("normal", "closed")
local recipes = fixture()
recipes["synthetic-diamond"].ingredients[1].amount = 10
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["synthetic-diamond"].maximum_productivity == nil,
	"A synthetic diamond recipe with a different graphite cost stays unchanged")

print("test_bzcarbon_loops: ok")
