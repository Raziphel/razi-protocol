---@diagnostic disable: missing-fields
-- BZ Silicon's silica-to-matter loop closes only when both audited recipes match.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture(sand_name)
	return {
		["silica-from-sand-maraxsis"] = {
			energy_required = 0.8,
			ingredients = { { type = "item", name = sand_name or "kr-sand", amount = 1 } },
			results = { { type = "item", name = "silica", amount = 5 } },
			allow_productivity = true,
		},
		["kr-silica-to-matter"] = {
			ingredients = { { type = "item", name = "silica", amount = 20 } },
			results = {
				{
					type = "fluid",
					name = "kr-matter",
					amount = 0.65,
					ignored_by_productivity = 0.65,
					ignored_by_stats = 0.65,
				},
			},
			allow_productivity = true,
		},
	}
end

local function applied(raw)
	local matter = raw.recipe["kr-silica-to-matter"].results[1]
	return raw.recipe["silica-from-sand-maraxsis"].maximum_productivity == 0
		and matter.amount == 0.45 and matter.ignored_by_productivity == 0.45 and matter.ignored_by_stats == 0.45
end

support.gate(loops, function()
	return fixture("kr-sand")
end, applied)

support.level("normal", "closed")
local raw = support.install(fixture("sand"))
loops.data_final_fixes()
check(applied(raw), "The original sand ingredient name also closes the silica loop")
check(support.logged("silica-from-sand-maraxsis takes no productivity") == 1,
	"The silica productivity cap logs its change")
check(support.logged("kr-silica-to-matter gives 0.45 matter") == 1, "The matter reduction logs its change")

local changed_matter = fixture("kr-sand")
changed_matter["kr-silica-to-matter"].results[1].ignored_by_stats = 0.6
raw = support.install(changed_matter)
local before = support.copy(raw.recipe)
loops.data_final_fixes()
check(support.same(raw.recipe, before)
	and support.logged("silica-from-sand-maraxsis") == 0 and support.logged("kr-silica-to-matter") == 0,
	"A changed matter result stays untouched with its silica partner")

local changed_silica = fixture("kr-sand")
changed_silica["silica-from-sand-maraxsis"].results[1].amount = 4
raw = support.install(changed_silica)
before = support.copy(raw.recipe)
loops.data_final_fixes()
check(support.same(raw.recipe, before)
	and support.logged("silica-from-sand-maraxsis") == 0 and support.logged("kr-silica-to-matter") == 0,
	"A changed silica result leaves both recipes untouched")

print("test_bzsilicon_loops: ok")
