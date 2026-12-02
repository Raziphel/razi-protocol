-- Inserter rows in Logistics, without a Factorio binary.
-- Run from the mod root: lua5.2 tests/lua/test_ui_inserter_rows.lua
---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then error(message, 2) end
end

local small = { { -0.15, -0.15 }, { 0.15, 0.15 } }
local function arm(source, pickup, insert, box)
	return { energy_source = source, pickup_position = pickup, insert_position = insert, collision_box = box or small }
end
local electric = { type = "electric" }

local raw = {
	["item-subgroup"] = {
		inserter = { type = "item-subgroup", name = "inserter", group = "logistics", order = "c" },
		other = { type = "item-subgroup", name = "other", group = "logistics", order = "z" },
	},
	inserter = {
		["burner-inserter"] = arm({ type = "burner" }, { 0, -1 }, { 0, 1.2 }),
		["steam-inserter"] = arm({ type = "fluid", fluid_box = { filter = "steam" } }, { 0, -1 }, { 0, 1.2 }),
		["fast-inserter"] = arm(electric, { 0, -1 }, { 0, 1.2 }),
		["long-handed-inserter"] = arm(electric, { x = 0, y = -2 }, { x = 0, y = 2.2 }),
		["big-inserter"] = arm(electric, { 0.5, -2.3 }, { -0.5, 2.3 }, { { -0.8, -0.8 }, { 0.8, 0.8 } }),
		["heat-inserter"] = arm({ type = "heat" }, { 0, -1 }, { 0, 1.2 }),
		["lubricant-inserter"] = arm({ type = "fluid", fluid_box = { filter = "lubricant" } }, { 0, -1 }, { 0, 1.2 }),
		["elsewhere-inserter"] = arm(electric, { 0, -1 }, { 0, 1.2 }),
	},
	item = {},
	recipe = {
		["long-handed-inserter"] = { results = { { type = "item", name = "long-handed-inserter", amount = 1 } } },
		["heat-inserter-recycling"] = { subgroup = "inserter",
			ingredients = { { type = "item", name = "heat-inserter", amount = 1 } }, results = {} },
		["fast-inserter-macerating"] = { subgroup = "inserter", main_product = "fast-inserter-dust",
			ingredients = { { type = "item", name = "fast-inserter", amount = 1 } } },
		["burner-inserter-recycling"] = { subgroup = "inserter",
			ingredients = { { type = "item", name = "burner-inserter", amount = 1 } }, results = {} },
	},
}
for name in pairs(raw.inserter) do
	raw.item[name] = { subgroup = name == "elsewhere-inserter" and "other" or "inserter", place_result = name }
end
local logged = {}
rawset(_G, "log", function(message) logged[#logged + 1] = message end)
rawset(_G, "data", {
	raw = raw,
	extend = function(_, prototypes)
		for _, prototype in ipairs(prototypes) do
			raw[prototype.type] = raw[prototype.type] or {}
			raw[prototype.type][prototype.name] = prototype
		end
	end,
})

local rows = require("prototypes.ui.inserter_rows")
check(rows.reach(raw.inserter["fast-inserter"]) == 1, "A plain arm reaches one tile")
check(rows.reach(raw.inserter["long-handed-inserter"]) == 2, "A long arm reaches two tiles")
check(rows.reach(raw.inserter["big-inserter"]) == 2, "A 2x2 arm reaching 2.3 from its centre is long")

rows.data_final_fixes()

local expected = {
	["burner-inserter"] = "inserter",
	["steam-inserter"] = "inserter",
	["fast-inserter"] = "razi-inserters-electric",
	["long-handed-inserter"] = "razi-inserters-long",
	["big-inserter"] = "razi-inserters-long",
	["heat-inserter"] = "razi-inserters-heat",
	["lubricant-inserter"] = "razi-inserters-fluid",
	["elsewhere-inserter"] = "other",
}
for name, subgroup in pairs(expected) do
	check(raw.item[name].subgroup == subgroup, name .. " must be in " .. subgroup .. ", is in " .. tostring(raw.item[name].subgroup))
end

local subgroups = raw["item-subgroup"]
check(subgroups["razi-inserters-electric"].group == "logistics" and subgroups["razi-inserters-electric"].order == "c-a",
	"Rows follow the source subgroup in its group")
check(subgroups["razi-inserters-fluid"].order == "c-d", "The lubricant row comes last")

check(raw.recipe["long-handed-inserter"].subgroup == nil, "A recipe without its own subgroup follows its item")
check(raw.recipe["heat-inserter-recycling"].subgroup == "razi-inserters-heat", "Recycling moves with its inserter")
check(raw.recipe["fast-inserter-macerating"].subgroup == "razi-inserters-electric", "Macerating moves with its inserter")
check(raw.recipe["burner-inserter-recycling"].subgroup == "inserter", "The burner row keeps its recipes")
check(#logged == 4, "Each row logs once")

print("test_ui_inserter_rows: ok")
