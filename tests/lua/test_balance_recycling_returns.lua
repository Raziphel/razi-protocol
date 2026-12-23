---@diagnostic disable: missing-fields
-- Recycling returns a quarter of the cheapest recipe at most (prototypes/balance/Krastorio2/recycling_returns.lua), on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_balance_recycling_returns.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local fix = require("prototypes.balance.Krastorio2.recycling_returns")

local function fixture()
	return {
		["glass-recycling"] = { results = { { type = "item", name = "kr-sand", amount = 1 } } },
		["kr-glass-recycling"] = { results = { { type = "item", name = "kr-sand", amount = 1, extra_count_fraction = 0 } } },
		["kr-coke-recycling"] = { results = {
			{ type = "item", name = "carbon", amount = 0, extra_count_fraction = 0.25 },
			{ type = "item", name = "coal", amount = 0, extra_count_fraction = 0.25 },
		} },
		["silicon-recycling"] = { results = {
			{ type = "item", name = "silica", amount = 2, extra_count_fraction = 0.5 },
			{ type = "item", name = "coal", amount = 0, extra_count_fraction = 0.25 },
		} },
		["tin-plate-recycling"] = { results = { { type = "item", name = "tin-ore", amount = 0,
			extra_count_fraction = 0.25 } } },
		["gold-plate-recycling"] = { results = { { type = "item", name = "gold-ore", amount = 1 } } },
		["igrys-glass-recycling"] = {
			ingredients = { { type = "item", name = "igrys-glass", amount = 1 } },
			results = {
				{ type = "item", name = "kr-glass", amount = 0, extra_count_fraction = 0.25 },
				{ type = "item", name = "stone", amount = 2, extra_count_fraction = 0.5 },
			},
		},
		["kr-crush-burner-inserter"] = { results = {
			{ type = "item", name = "kr-inserter-parts", amount = 1 }, { type = "item", name = "iron-plate", amount = 1 } } },
		["explosives-recycling"] = {
			ingredients = { { type = "item", name = "explosives", amount = 1 } },
			results = {
				{ type = "item", name = "sulfur", amount = 0, extra_count_fraction = 0.75 },
				{ type = "item", name = "carbon", amount = 0, extra_count_fraction = 0.625 },
			},
		},
	}
end

local raw = support.install(fixture())
fix.data_final_fixes()
local recipes = raw.recipe
check(recipes["glass-recycling"].results[1].amount == 0 and recipes["glass-recycling"].results[1].extra_count_fraction == 0.5,
	"Glass returns half a sand")
check(recipes["kr-glass-recycling"].results[1].amount == 0 and recipes["kr-glass-recycling"].results[1].extra_count_fraction == 0.5,
	"K2 glass returns half a sand")
check(recipes["kr-coke-recycling"].results[1].name == "wood"
	and recipes["kr-coke-recycling"].results[1].extra_count_fraction == 0.25
	and recipes["kr-coke-recycling"].results[2].name == "coal"
	and recipes["kr-coke-recycling"].results[2].extra_count_fraction == 0.25,
	"Coke recycling returns a quarter of wood and coal")
check(recipes["silicon-recycling"].results[1].amount == 1
	and recipes["silicon-recycling"].results[1].extra_count_fraction == 0.5
	and recipes["silicon-recycling"].results[2].extra_count_fraction == 0.08,
	"Silicon recycling returns 1.5 silica and 0.08 coal")
check(recipes["tin-plate-recycling"].results[1].name == "tin-plate"
	and recipes["tin-plate-recycling"].results[1].extra_count_fraction == 0.25,
	"A tin plate recycler returns a quarter of a plate")
check(recipes["gold-plate-recycling"].results[1].name == "gold-plate"
	and recipes["gold-plate-recycling"].results[1].extra_count_fraction == 0.25,
	"A gold plate recycler returns a quarter of a plate")
local igrys = recipes["igrys-glass-recycling"].results
check(#igrys == 1 and igrys[1].name == "stone" and igrys[1].amount == 1
	and igrys[1].extra_count_fraction == 0.25, "Igrys glass recycling returns only a quarter of the net stone cost")
check(recipes["kr-crush-burner-inserter"].results[1].amount == 0 and recipes["kr-crush-burner-inserter"].results[1].extra_count_fraction == 0.5
	and recipes["kr-crush-burner-inserter"].results[2].amount == 1, "The burner inserter crusher returns half a part and keeps the plate")
local explosives = recipes["explosives-recycling"].results
check(explosives[1].name == "sulfur" and explosives[1].amount == 0 and explosives[1].extra_count_fraction == 0.125
	and explosives[2].name == "coal" and explosives[2].amount == 0 and explosives[2].extra_count_fraction == 0.125,
	"The intercepted explosives recipe returns a quarter of its ingredients")
check(support.logged("razi-protocol: glass-recycling returns 0.5 kr-sand") == 1
	and support.logged("razi-protocol: kr-glass-recycling returns 0.5 kr-sand") == 1
	and support.logged("kr-coke-recycling returns 0.25 wood") == 1
	and support.logged("silicon-recycling returns 1.5 silica") == 1
	and support.logged("silicon-recycling returns 0.08 coal") == 1
	and support.logged("tin-plate-recycling returns 0.25 tin-plate") == 1
	and support.logged("gold-plate-recycling returns 0.25 gold-plate") == 1
	and support.logged("igrys-glass-recycling returns 1.25 stone") == 1
	and support.logged("kr-crush-burner-inserter returns half a part") == 1
	and support.logged("explosives-recycling returns a quarter") == 1 and #support.logs == 10, "A line for each change")
check(support.logs[1]:find("^razi%-protocol: "), "Lines start with the mod name")

-- A second run finds the new numbers and changes nothing.
support.logs = {}
fix.data_final_fixes()
check(#support.logs == 0, "A second run changes nothing")

raw = support.install({["gold-plate-recycling"] = {results = {
	{type = "item", name = "gold-ore", amount = 0, extra_count_fraction = 0.25},
}}})
fix.data_final_fixes()
check(raw.recipe["gold-plate-recycling"].results[1].name == "gold-plate"
	and raw.recipe["gold-plate-recycling"].results[1].extra_count_fraction == 0.25,
	"The Lignumis gold recycler return of a quarter ore becomes a quarter plate")

raw = support.install({["gold-plate-recycling"] = {results = {
	{type = "item", name = "gold-ore", amount = 0, extra_count_fraction = 0.5},
}}})
local gold_before = support.copy(raw)
fix.data_final_fixes()
check(support.same(raw, gold_before), "A gold recycler with a different ore return stays unchanged")

-- A recycler with a different return is not changed.
raw = support.install({
	["kr-glass-recycling"] = { results = { { type = "item", name = "kr-sand", amount = 2 } } },
	["igrys-glass-recycling"] = {
		ingredients = { { type = "item", name = "igrys-glass", amount = 1 } },
		results = {
			{ type = "item", name = "kr-glass", amount = 1, extra_count_fraction = 0 },
			{ type = "item", name = "stone", amount = 2, extra_count_fraction = 0.5 },
		},
	},
	["explosives-recycling"] = { ingredients = { { type = "item", name = "explosives", amount = 1 } }, results = {
		{ type = "item", name = "sulfur", amount = 0, extra_count_fraction = 0.75 },
		{ type = "item", name = "carbon", amount = 0, extra_count_fraction = 0.5 },
	} },
})
local different_before = support.copy(raw)
fix.data_final_fixes()
check(support.same(raw, different_before) and #support.logs == 0, "Different glass recycler compositions stay unchanged")

-- Numbers the authors changed are left alone: glass at a quarter already, gold at half, a part with a fraction.
raw = support.install({
	["glass-recycling"] = { results = { { type = "item", name = "kr-sand", amount = 0, extra_count_fraction = 0.5 } } },
	["kr-coke-recycling"] = { results = {
		{ type = "item", name = "carbon", amount = 0, extra_count_fraction = 0.5 },
		{ type = "item", name = "coal", amount = 0, extra_count_fraction = 0.25 },
	} },
	["silicon-recycling"] = { results = {
		{ type = "item", name = "silica", amount = 3 },
		{ type = "item", name = "coal", amount = 0, extra_count_fraction = 0.25 },
	} },
	["tin-plate-recycling"] = { results = { { type = "item", name = "tin-ore", amount = 0, extra_count_fraction = 0.5 } } },
	["gold-plate-recycling"] = { results = { { type = "item", name = "gold-ore", amount = 0, extra_count_fraction = 0.5 } } },
	["kr-crush-burner-inserter"] = { results = { { type = "item", name = "kr-inserter-parts", amount = 1, extra_count_fraction = 0.25 } } },
})
local before = support.copy(raw)
fix.data_final_fixes()
check(support.same(raw, before) and #support.logs == 0, "Changed numbers stay and nothing is logged")
support.install({})
fix.data_final_fixes()
check(#support.logs == 0, "No recipes, no change")

-- The second product of coke and silicon and the ore of a tin plate are compared too.
raw = support.install({
	["kr-coke-recycling"] = { results = {
		{ type = "item", name = "carbon", amount = 0, extra_count_fraction = 0.25 },
		{ type = "item", name = "coal", amount = 0, extra_count_fraction = 0.5 },
	} },
	["silicon-recycling"] = { results = {
		{ type = "item", name = "silica", amount = 2, extra_count_fraction = 0.5 },
		{ type = "item", name = "coal", amount = 0, extra_count_fraction = 0.5 },
	} },
	["tin-plate-recycling"] = { results = { { type = "item", name = "tin-ore", amount = 1 } } },
})
before = support.copy(raw)
fix.data_final_fixes()
check(support.same(raw, before) and #support.logs == 0,
	"A different coal return of coke or silicon and a different tin ore return stay unchanged")

-- Through the level.
---@param data_raw table
support.gate(loops, fixture, function(data_raw)
	local results = data_raw.recipe["explosives-recycling"].results
	local igrys_results = data_raw.recipe["igrys-glass-recycling"].results
	return data_raw.recipe["glass-recycling"].results[1].extra_count_fraction == 0.5
		and data_raw.recipe["kr-coke-recycling"].results[1].name == "wood"
		and data_raw.recipe["silicon-recycling"].results[1].amount == 1
		and data_raw.recipe["tin-plate-recycling"].results[1].name == "tin-plate"
		and data_raw.recipe["gold-plate-recycling"].results[1].name == "gold-plate"
		and #igrys_results == 1 and igrys_results[1].name == "stone" and igrys_results[1].extra_count_fraction == 0.25
		and results[1].extra_count_fraction == 0.125 and results[2].name == "coal"
end)

print("test_balance_recycling_returns: ok")
