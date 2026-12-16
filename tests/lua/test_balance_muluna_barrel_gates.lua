---@diagnostic disable: missing-fields
-- Barrels of Muluna open with the technology of their fluid (prototypes/balance/planet-muluna/barrel_gates.lua), on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_balance_muluna_barrel_gates.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check

rawset(_G, "defines", { prototypes = { item = { item = 1 } } })

local fix = require("prototypes.balance.planet-muluna.barrel_gates")

local function barrel(name, fluid)
	local fluid_entry = { type = "fluid", name = fluid, amount = 50 }
	local barrel_name = name:gsub("^empty%-", "")
	if name:find("^empty%-") then
		return { type = "recipe", name = name,
			ingredients = { { type = "item", name = barrel_name, amount = 1 } },
			results = { fluid_entry, { type = "item", name = "barrel", amount = 1 } } }
	end
	return { type = "recipe", name = name,
		ingredients = { fluid_entry, { type = "item", name = "barrel", amount = 1 } },
		results = { { type = "item", name = name, amount = 1 } } }
end

local function unlock(recipe)
	return { type = "unlock-recipe", recipe = recipe }
end

local function names(technology)
	local result = {}
	for _, effect in ipairs(technology.effects) do
		result[effect.recipe] = true
	end

	return result
end

-- hidden: the technology of the acid is hidden.
local function install(hidden)
	return support.install({
		["water-barrel"] = barrel("water-barrel", "water"),
		["empty-water-barrel"] = barrel("empty-water-barrel", "water"),
		["sulfuric-acid-barrel"] = barrel("sulfuric-acid-barrel", "sulfuric-acid"),
		["empty-sulfuric-acid-barrel"] = barrel("empty-sulfuric-acid-barrel", "sulfuric-acid"),
		["hidden-acid-barrel"] = barrel("hidden-acid-barrel", "hidden-acid"),
		["empty-hidden-acid-barrel"] = barrel("empty-hidden-acid-barrel", "hidden-acid"),
		["missing-acid-barrel"] = barrel("missing-acid-barrel", "missing-acid"),
		["empty-missing-acid-barrel"] = barrel("empty-missing-acid-barrel", "missing-acid"),
		["sulfuric-acid"] = { type = "recipe", name = "sulfuric-acid",
			results = { { type = "fluid", name = "sulfuric-acid", amount = 50 } } },
		["hidden-acid-source"] = { type = "recipe", name = "hidden-acid-source",
			results = { { type = "fluid", name = "hidden-acid", amount = 50 } } },
		["missing-acid-source"] = { type = "recipe", name = "missing-acid-source",
			results = { { type = "fluid", name = "missing-acid", amount = 50 } } },
	}, {
		["fluid-handling"] = { effects = {} },
		["fluid-barreling"] = { effects = {
			unlock("water-barrel"), unlock("empty-water-barrel"), unlock("sulfuric-acid-barrel"),
			unlock("empty-sulfuric-acid-barrel"), unlock("hidden-acid-barrel"), unlock("empty-hidden-acid-barrel"),
			unlock("missing-acid-barrel"), unlock("empty-missing-acid-barrel") } },
		["sulfur-processing"] = { hidden = hidden, effects = { unlock("sulfuric-acid") } },
		["hidden-acid-processing"] = { effects = { unlock("hidden-acid-source") } },
		["missing-acid-processing"] = { effects = { unlock("missing-acid-source") } },
	}, {
		item = {
			barrel = { name = "barrel", hidden = false },
			["sulfuric-acid-barrel"] = { name = "sulfuric-acid-barrel", hidden = false },
			["hidden-acid-barrel"] = { name = "hidden-acid-barrel", hidden = true },
		},
		tile = { water = { fluid = "water" } },
		planet = { nauvis = { map_gen_settings = { autoplace_settings = { tile = { settings = { water = {} } } } } } },
	})
end

local function run(mod_list, enabled)
	rawset(_G, "mods", mod_list)
	rawset(_G, "settings", { startup = { ["razi-muluna-barrel-gates"] = { value = enabled } } })
	fix.data_final_fixes()
end

-- The barrels of the acid move to the technology that makes it; the water, which is pumped with no research, stays.
local raw = install()
run({ ["planet-muluna"] = "2.9.14" }, true)
local gated = names(raw.technology["sulfur-processing"])
local barreling = names(raw.technology["fluid-barreling"])
check(gated["sulfuric-acid-barrel"] and gated["empty-sulfuric-acid-barrel"], "The acid barrels open with sulfur processing")
check(not barreling["sulfuric-acid-barrel"] and not barreling["empty-sulfuric-acid-barrel"], "The acid barrels leave fluid barreling")
local hidden_acid = names(raw.technology["hidden-acid-processing"])
check(hidden_acid["hidden-acid-barrel"], "The hidden barrel fill moves to hidden-acid processing")
check(barreling["empty-hidden-acid-barrel"] and not hidden_acid["empty-hidden-acid-barrel"],
	"A drain that consumes a hidden barrel stays on fluid barreling")
local missing_acid = names(raw.technology["missing-acid-processing"])
check(missing_acid["missing-acid-barrel"] and missing_acid["empty-missing-acid-barrel"]
	and not barreling["empty-missing-acid-barrel"],
	"A missing barrel item is not treated as a hidden barrel")
check(barreling["water-barrel"] and barreling["empty-water-barrel"] and not gated["water-barrel"], "The water barrels stay")
check(support.logged("barrels of sulfuric-acid unlocked by: sulfur-processing") == 1
	and support.logged("barrels of hidden-acid unlocked by: hidden-acid-processing") == 1
	and support.logged("moved the barrels of 3 fluids, kept 2 (hidden-acid, water)") == 1
	and support.logs[1]:find("^razi%-protocol: "), "The log names the move")

-- A hidden technology gets nothing: the acid keeps its place.
raw = install(true)
run({ ["planet-muluna"] = "2.9.14" }, true)
check(#raw.technology["sulfur-processing"].effects == 1, "A hidden technology gets no barrels")
check(names(raw.technology["fluid-barreling"])["sulfuric-acid-barrel"], "The acid barrels stay where they were")

-- Off, or without Muluna: nothing changes and nothing is logged.
raw = install()
run({ ["planet-muluna"] = "2.9.14" }, false)
check(names(raw.technology["fluid-barreling"])["sulfuric-acid-barrel"] and #raw.technology["sulfur-processing"].effects == 1
	and #support.logs == 0, "Off changes nothing")
raw = install()
run({}, true)
check(names(raw.technology["fluid-barreling"])["sulfuric-acid-barrel"] and #raw.technology["sulfur-processing"].effects == 1
	and #support.logs == 0, "Without Muluna nothing changes")
