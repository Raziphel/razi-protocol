---@diagnostic disable: missing-fields, lowercase-global, inject-field, need-check-nil
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local unlocks = require("prototypes.fixes.Moshine.raw_data_unlocks")
local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local function effect_count(technology, recipe_name)
	local count = 0
	for _, effect in ipairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
			count = count + 1
		end
	end
	return count
end

local function run(active_mods, technologies, recipes)
	logs = {}
	rawset(_G, "mods", active_mods)
	rawset(_G, "data", { raw = { technology = technologies, recipe = recipes } })
	unlocks.data_final_fixes()
	return logs
end

local recipes = {
	["datacell-raw-data"] = { name = "datacell-raw-data", enabled = false },
	["datacell-remove-raw-data"] = { name = "datacell-remove-raw-data", enabled = false },
}
local extractor = { effects = { { type = "unlock-recipe", recipe = "data-extractor" } } }
logs = run({ Moshine = "1.2.14", bzsilicon = "2.0.19" },
	{ ["moshine-tech-data-extractor"] = extractor }, recipes)
check(effect_count(extractor, "datacell-raw-data") == 1
	and effect_count(extractor, "datacell-remove-raw-data") == 1,
	"the BZ Silicon technology re-declaration gets both missing raw data cell unlocks")
check(#logs == 2, "each restored prototype unlock is logged")

extractor = { effects = {
	{ type = "unlock-recipe", recipe = "datacell-raw-data" },
	{ type = "unlock-recipe", recipe = "datacell-remove-raw-data" },
} }
logs = run({ Moshine = "1.2.14" }, { ["moshine-tech-data-extractor"] = extractor }, recipes)
check(effect_count(extractor, "datacell-raw-data") == 1
	and effect_count(extractor, "datacell-remove-raw-data") == 1 and #logs == 0,
	"existing unlocks are left unchanged")

extractor = { effects = {} }
local other_technology = { effects = { { type = "unlock-recipe", recipe = "datacell-raw-data" } } }
logs = run({ Moshine = "1.2.14" }, {
	["moshine-tech-data-extractor"] = extractor,
	other = other_technology,
}, recipes)
check(effect_count(extractor, "datacell-raw-data") == 0
	and effect_count(extractor, "datacell-remove-raw-data") == 1 and #logs == 1,
	"a recipe unlocked by another technology is not added a second time")

logs = run({ Moshine = "1.2.14" }, {}, recipes)
check(#logs == 0, "missing extractor technology is ignored")
logs = run({}, { ["moshine-tech-data-extractor"] = { effects = {} } }, recipes)
check(#logs == 0, "missing Moshine is ignored")

print("test_moshine_raw_data_unlocks: ok")
