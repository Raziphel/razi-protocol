---@diagnostic disable: lowercase-global, inject-field, need-check-nil
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local migration = require("scripts.migration.moshine_raw_data")
local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local function run(active_mods, forces)
	logs = {}
	rawset(_G, "script", { active_mods = active_mods })
	rawset(_G, "game", { forces = forces })
	migration.on_configuration_changed()
	return logs
end

local extractor_effects = {
	{ type = "unlock-recipe", recipe = "datacell-raw-data" },
	{ type = "unlock-recipe", recipe = "datacell-remove-raw-data" },
}

local function make_force(researched, raw_enabled, remove_enabled, effects)
	return {
		name = "player",
		technologies = {
			["moshine-tech-data-extractor"] = { researched = researched, prototype = { effects = effects } },
		},
		recipes = {
			["datacell-raw-data"] = { enabled = raw_enabled },
			["datacell-remove-raw-data"] = { enabled = remove_enabled },
		},
	}
end

local force = make_force(true, false, false, extractor_effects)
logs = run({ Moshine = "1.2.14" }, { player = force })
check(force.recipes["datacell-raw-data"].enabled
	and force.recipes["datacell-remove-raw-data"].enabled and #logs == 2,
	"a researched extractor restores both disabled recipes in an existing save")

force = make_force(true, true, false, extractor_effects)
logs = run({ Moshine = "1.2.14" }, { player = force })
check(force.recipes["datacell-raw-data"].enabled
	and force.recipes["datacell-remove-raw-data"].enabled and #logs == 1,
	"only disabled recipes are changed")

force = make_force(false, false, false, extractor_effects)
logs = run({ Moshine = "1.2.14" }, { player = force })
check(not force.recipes["datacell-raw-data"].enabled
	and not force.recipes["datacell-remove-raw-data"].enabled and #logs == 0,
	"an unresearched extractor does not enable the recipes")

force = make_force(true, false, false, {})
logs = run({ Moshine = "1.2.14" }, { player = force })
check(not force.recipes["datacell-raw-data"].enabled
	and not force.recipes["datacell-remove-raw-data"].enabled and #logs == 0,
	"a researched extractor does not enable recipes it no longer unlocks")

force = make_force(true, false, false, extractor_effects)
force.technologies["moshine-tech-data-extractor"] = nil
force.recipes["datacell-remove-raw-data"] = nil
logs = run({ Moshine = "1.2.14" }, { player = force })
check(not force.recipes["datacell-raw-data"].enabled and #logs == 0,
	"missing technology or recipe is ignored")

force = make_force(true, false, false, extractor_effects)
logs = run({}, { player = force })
check(not force.recipes["datacell-raw-data"].enabled
	and not force.recipes["datacell-remove-raw-data"].enabled and #logs == 0,
	"the migration does nothing without Moshine")

print("test_moshine_raw_data_migration: ok")
