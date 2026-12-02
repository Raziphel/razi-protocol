---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Visible items of other mods that nothing makes are hidden; one that gained a source stays.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local function item(name)
	return { type = "item", name = name, stack_size = 50 }
end

local fix = require("prototypes.fixes.common.orphan_items")

rawset(_G, "data", { raw = {
	item = {
		["s6x-pollution-filter-green"] = item("s6x-pollution-filter-green"),
		yir_fuel_energy = item("yir_fuel_energy"),
		fu_space_probe_science_item_1 = item("fu_space_probe_science_item_1"),
		["weathered-artifact"] = item("weathered-artifact"),
		ske_nanometal_plate = item("ske_nanometal_plate"),
	},
	recipe = {
		-- never unlocked
		fu_space_probe_science_recipe_1 = { name = "fu_space_probe_science_recipe_1", enabled = false,
			results = { { type = "item", name = "fu_space_probe_science_item_1", amount = 200 } } },
		-- a later version of Skewer gives the plate a recipe
		ske_nanometal_plate = { name = "ske_nanometal_plate", enabled = false,
			results = { { type = "item", name = "ske_nanometal_plate", amount = 1 } } },
	},
	technology = {
		shattered = { name = "shattered", effects = { { type = "unlock-recipe", recipe = "ske_nanometal_plate" } } },
	},
	-- with Lignumis, moon-eneas makes the vault drop the artifact
	resource = { ["vault-eneas"] = { name = "vault-eneas",
		minable = { results = { { type = "item", name = "weathered-artifact", amount = 3 } } } } },
} })

fix.data_final_fixes()
local items = data.raw.item
check(items["s6x-pollution-filter-green"].hidden and items.yir_fuel_energy.hidden
	and items.fu_space_probe_science_item_1.hidden, "the items nothing makes are hidden")
check(not items["weathered-artifact"].hidden, "a mined item stays")
check(not items.ske_nanometal_plate.hidden, "an item with an unlocked recipe stays")
check(#logs == 3 and logs[1] == "razi-protocol: item s6x-pollution-filter-green is hidden, nothing makes it",
	"each change is logged")

-- Without the mods nothing happens.
logs = {}
rawset(_G, "data", { raw = { item = {}, recipe = {} } })
fix.data_final_fixes()
check(#logs == 0, "silent without the items")

print("test_mod_fixes_orphan_items: ok")
