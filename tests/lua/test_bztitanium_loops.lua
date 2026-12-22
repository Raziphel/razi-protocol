---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")
local fix = require("prototypes.balance.bztitanium.loops")

local function fixture()
	return {
		["kr-titanium-ore-to-matter"] = {
			allow_productivity = true,
			ingredients = { { type = "item", name = "titanium-ore", amount = 10 } },
			results = { {
				type = "fluid", name = "kr-matter", amount = 8,
				ignored_by_productivity = 8, ignored_by_stats = 8,
			} },
		},
		["titanium-sublimation"] = {
			allow_productivity = true,
			ingredients = { { type = "item", name = "titanium-plate", amount = 1 } },
			results = {
				{ type = "fluid", name = "vacuum", amount = 100 },
				{ type = "item", name = "stone", amount = 1 },
			},
		},
	}
end

---@param raw table
local function closed(raw)
	local matter = raw.recipe["kr-titanium-ore-to-matter"].results[1]
	return matter.amount == 6.5 and matter.ignored_by_productivity == 6.5 and matter.ignored_by_stats == 6.5
		and raw.recipe["titanium-sublimation"].results[2].ignored_by_productivity == nil
end

support.level("easy", "closed")
local raw = support.install(fixture())
local before = support.copy(raw.recipe)
loops.data_final_fixes()
check(support.same(raw.recipe, before) and #support.logs == 0, "Open leaves both titanium loops unchanged")

support.level("normal", "closed")
raw = support.install(fixture())
loops.data_final_fixes()
check(closed(raw), "Closed lowers only the titanium matter return")

support.level("hard", "closed")
raw = support.install(fixture())
loops.data_final_fixes()
local matter = raw.recipe["kr-titanium-ore-to-matter"].results[1]
local stone = raw.recipe["titanium-sublimation"].results[2]
check(matter.amount == 2.5 and matter.ignored_by_productivity == 2.5 and matter.ignored_by_stats == 2.5,
	"Strict lowers titanium matter to 2.5")
check(stone.ignored_by_productivity == 1 and stone.ignored_by_stats == 1,
	"Strict keeps sublimation stone out of productivity and stats")
check(raw.recipe["titanium-sublimation"].results[1].ignored_by_productivity == nil,
	"Strict does not mark sublimation vacuum as a catalyst")
check(support.logged("kr-titanium-ore-to-matter gives 6.5 matter") == 1
	and support.logged("kr-titanium-ore-to-matter gives 2.5 matter") == 1
	and support.logged("titanium-sublimation stone ignores productivity") == 1,
	"each titanium loop change is logged")

local changed = fixture()
changed["kr-titanium-ore-to-matter"].results[1].amount = 7
raw = support.install(changed)
local changed_before = support.copy(raw.recipe["kr-titanium-ore-to-matter"])
fix.data_final_fixes()
check(support.same(raw.recipe["kr-titanium-ore-to-matter"], changed_before) and #support.logs == 0,
	"a changed titanium matter recipe stays untouched")

print("test_bztitanium_loops: ok")
