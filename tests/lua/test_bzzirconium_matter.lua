---@diagnostic disable: missing-fields
-- BZ Zirconium's zircon-to-matter recipe is reduced only for its original prototype.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["kr-zircon-to-matter"] = {
			ingredients = { { type = "item", name = "zircon", amount = 10 } },
			results = {
				{
					type = "fluid",
					name = "kr-matter",
					amount = 6,
					ignored_by_productivity = 6,
					ignored_by_stats = 6,
				},
			},
		},
	}
end

local function applied(raw)
	local matter = raw.recipe["kr-zircon-to-matter"].results[1]
	return matter.amount == 5 and matter.ignored_by_productivity == 5 and matter.ignored_by_stats == 5
end

support.gate(loops, fixture, applied)

support.level("normal", "closed")
local raw = support.install(fixture())
loops.data_final_fixes()
check(applied(raw), "The matching zircon conversion produces five matter")
check(support.logged("kr-zircon-to-matter") == 1, "The zircon matter adjustment logs its change")

local changed = fixture()
changed["kr-zircon-to-matter"].results[1].ignored_by_stats = 5
raw = support.install(changed)
local before = support.copy(raw.recipe)
loops.data_final_fixes()
check(support.same(raw.recipe, before) and support.logged("kr-zircon-to-matter") == 0,
	"A changed zircon matter result stays untouched")

print("test_bzzirconium_matter: ok")
