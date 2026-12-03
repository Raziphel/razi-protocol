---@diagnostic disable: missing-fields
-- BZ Silicon's silica-to-matter loop closes only when both audited recipes match.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["silica-from-sand-maraxsis"] = {
			ingredients = { { type = "item", name = "sand", amount = 1 } },
			results = { { type = "item", name = "silica", amount = 5 } },
			allow_productivity = true,
		},
		["kr-silica-to-matter"] = {
			ingredients = { { type = "item", name = "silica", amount = 20 } },
			results = { { type = "fluid", name = "kr-matter", amount = 0.65 } },
			allow_productivity = true,
		},
	}
end

support.gate(loops, fixture, function(raw)
	return raw.recipe["silica-from-sand-maraxsis"].maximum_productivity == 0
		and raw.recipe["kr-silica-to-matter"].results[1].amount == 0.45
end)

support.level("normal", "closed")
local recipes = fixture()
recipes["silica-from-sand-maraxsis"].results[1].amount = 4
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["silica-from-sand-maraxsis"].maximum_productivity == nil
	and raw.recipe["kr-silica-to-matter"].results[1].amount == 0.65,
	"A changed silica source leaves both recipes unchanged")

print("test_bzsilicon_loops: ok")
