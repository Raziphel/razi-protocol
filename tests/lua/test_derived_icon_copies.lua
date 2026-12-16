package.path = "./?.lua;./?/init.lua;" .. package.path

---@param value any
---@return any
local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, entry in pairs(value) do result[copy(key)] = copy(entry) end
	return result
end

---@param left any
---@param right any
---@return boolean
local function equal(left, right)
	if type(left) ~= type(right) then return false end
	if type(left) ~= "table" then return left == right end
	for key, value in pairs(left) do
		if not equal(value, right[key]) then return false end
	end
	for key in pairs(right) do
		if left[key] == nil then return false end
	end
	return true
end

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then error(message, 2) end
end

local logs = {}
---@param message string
local function capture_log(message)
	logs[#logs + 1] = message
end
rawset(_G, "log", capture_log)

local final_icons = require("prototypes.ui.distinct_icons.final_icons")
local queue_icons = require("prototypes.ui.distinct_icons.queue_icons.init")
---@type table[]
local keep_icons = require("prototypes.ui.distinct_icons.keep_icons")
local function find_rule(module_name, prototype_type, name)
	for _, rule in ipairs(require(module_name).rules) do
		if rule.type == prototype_type and rule.name == name then return rule end
	end
	error("Missing fixture rule " .. module_name .. " " .. prototype_type .. " " .. name)
end
local uv_turret_rule = find_rule("prototypes.ui.distinct_icons.terrapalus", "item", "uv-turret")
local resonance_data_rule = find_rule("prototypes.ui.distinct_icons.exotic_space_industries", "item", "ei-resonance-data")
local iron_to = {{icon = "new-iron.png", icon_size = 64},
	{icon = "iron-mark.png", icon_size = 64, scale = 0.2, shift = {4, -4}}}
local gear_to = {{icon = "new-gear.png", icon_size = 64}}
local module_to = {{icon = "new-module.png", icon_size = 64}}
local warp_to = {{icon = "new-warp.png", icon_size = 64}}
local copper_to = {{icon = "new-copper.png", icon_size = 64},
	{icon = "copper-mark.png", icon_size = 64, scale = 0.2, shift = {4, 4}}}
local uv_to = {{icon = "new-uv-turret.png", icon_size = 64}}
local group_a_to = {{icon = "new-group-a.png", icon_size = 64}}
local group_b_to = {{icon = "new-group-b.png", icon_size = 64}}
local fuel_to = {{icon = "new-fuel.png", icon_size = 64}}
local tinted_to = {{icon = "new-tinted.png", icon_size = 64, tint = {0.2, 0.4, 0.8, 1}}}
local tint_fallback_to = {{icon = "new-tint-fallback.png", icon_size = 64}}
local x_to = {{icon = "new-x.png", icon_size = 64}}
local x_mk2_to = {{icon = "new-x-mk2.png", icon_size = 64}}
local y_to = {{icon = "new-y.png", icon_size = 64}}
local y_mk2_to = {{icon = "new-y-mk2.png", icon_size = 64}}
local tie_a_to = {{icon = "new-tie-a.png", icon_size = 64}}
local tie_b_to = {{icon = "new-tie-b.png", icon_size = 64}}

final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "test-source-iron", why = "fixture", group = 801,
	from = {icon = "old-iron.png", icon_size = 64}, to = iron_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "test-source-gear", why = "fixture", from = {icon = "old-gear.png", icon_size = 64}, to = gear_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "module", name = "test-source-module", why = "fixture", group = 802,
	from = {icon = "old-module.png", icon_size = 64}, to = module_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "warp-cell", why = "fixture", from = {icon = "old-warp.png", icon_size = 64}, to = warp_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "test-copper-plate", why = "fixture", from = {icon = "old-copper.png", icon_size = 64}, to = copper_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "test-source-uv-turret", why = "fixture",
	from = {icon = "old-uv-turret.png", icon_size = 64}, to = uv_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "test-group-source", why = "fixture", group = 803,
	from = {icon = "old-group.png", icon_size = 64}, to = group_a_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "overclocked-test-group-source", why = "fixture", group = 803,
	from = {icon = "old-group.png", icon_size = 64}, to = group_b_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "test-source-fuel", why = "fixture",
	from = {icon = "old-fuel.png", icon_size = 64}, to = fuel_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "test-tinted-source", why = "fixture",
	from = {icon = "old-tinted.png", icon_size = 64}, to = tinted_to,
}
final_icons.records[#final_icons.records + 1] = {
	type = "item", name = "test-tint-fallback-source", why = "fixture",
	from = {icons = {{icon = "old-tint-fallback.png", icon_size = 64, tint = {0.8, 0.9, 1, 1}}}},
	to = tint_fallback_to,
}
for _, fixture in ipairs({
	{type = "item", name = "test-x", from = "old-x.png", to = x_to},
	{type = "item", name = "test-x-mk2", from = "old-x.png", to = x_mk2_to},
	{type = "item", name = "test-y", from = "old-y.png", to = y_to},
	{type = "item", name = "test-y-mk2", from = "old-y.png", to = y_mk2_to},
	{type = "item", name = "test-tie-b", from = "old-tie.png", to = tie_b_to},
	{type = "item", name = "test-tie-a", from = "old-tie.png", to = tie_a_to},
}) do
	final_icons.records[#final_icons.records + 1] = {
		type = fixture.type,
		name = fixture.name,
		why = "fixture: derived source specificity",
		from = {icon = fixture.from, icon_size = 64},
		to = fixture.to,
	}
end

local keep_fixture = {type = "module", name = "overclocked-test-group-source"}
keep_icons[#keep_icons + 1] = keep_fixture

local maraxsis_slipstack = "__space-age__/graphics/icons/slipstack.png"
---@type DistinctIconRecord?
local artificial_record
---@type DistinctIconRecord?
local maraxsis_record
---@type DistinctIconRecord?
local mech_armor_record
---@type DistinctIconRecord?
local antimatter_record
for _, record in ipairs(queue_icons) do
	if record.type == "item" and record.name == "artificial-maraxsis-polylplast" then artificial_record = record end
	if record.type == "item" and record.name == "maraxsis-polylplast" then maraxsis_record = record end
	if record.type == "armor" and record.name == "mech-armor-mk2" then mech_armor_record = record end
	if record.type == "recipe" and record.name == "antimatter" then antimatter_record = record end
end
artificial_record = assert(artificial_record, "the artificial Maraxsis record is present")
maraxsis_record = assert(maraxsis_record, "the Maraxsis record is present")
mech_armor_record = assert(mech_armor_record, "the armor record is present")
antimatter_record = assert(antimatter_record, "the antimatter recipe record is present")
local mech_armor_from = assert(mech_armor_record.from, "the armor source icon is present")
local mech_armor_icon = assert(mech_armor_from.icon, "the armor source icon path is present")
local mech_armor_icon_size = mech_armor_from.icon_size or 64

---@type table<string, any>
local raw = {
	item = {
		["test-source-iron"] = {icons = copy(iron_to)},
		["bioluminescent-test-source-iron"] = {icons = {
			{icon = "old-iron.png", icon_size = 64, scale = 0.4},
			{icon = "item-glow.png", icon_size = 64, scale = 0.4},
		}},
		["test-source-ironx"] = {icon = "old-iron.png", icon_size = 64},
		["test-source-gear"] = {icons = copy(gear_to)},
		["warp-cell"] = {icons = copy(warp_to)},
		["bm-mech-armor-mk2"] = {icon = mech_armor_icon, icon_size = mech_armor_icon_size},
		["rabbasca-warp-cell-indicator-1"] = {icon = "old-warp.png", icon_size = 64},
		["test-copper-plate"] = {icons = copy(copper_to)},
		["test-source-uv-turret"] = {icons = copy(uv_to)},
		["uv-turret"] = {icons = uv_turret_rule.icons()},
		["ei-resonance-data"] = {icons = resonance_data_rule.icons()},
		["test-tinted-source"] = {icons = copy(tinted_to)},
		["test-tint-fallback-source"] = {icons = copy(tint_fallback_to)},
		["test-group-source"] = {icons = copy(group_a_to)},
		["overclocked-test-group-source"] = {icons = copy(group_b_to)},
		["test-source-fuel"] = {icons = copy(fuel_to)},
		["artificial-maraxsis-polylplast"] = {icons = copy(artificial_record.to)},
		["maraxsis-polylplast"] = {icons = copy(maraxsis_record.to)},
	},
	["assembling-machine"] = {
		["bioluminescent-test-source-iron"] = {icons = {{icon = "old-iron.png", icon_size = 64},
			{icon = "machine-glow.png", icon_size = 64}}},
	},
	beacon = {
		["harene-infused-test-source-gear"] = {icons = {{icon = "old-gear.png", icon_size = 64},
			{icon = "beacon-glow.png", icon_size = 64}}},
	},
	module = {
		["test-source-module"] = {icons = copy(module_to)},
		["overclocked-test-source-module"] = {icons = {{icon = "old-module.png", icon_size = 64},
			{icon = "module-glow.png", icon_size = 64}}},
		["overclocked-test-group-source"] = {icons = {{icon = "old-group.png", icon_size = 64}}},
	},
	armor = {
		["mech-armor-mk2"] = {icons = copy(mech_armor_record.to)},
	},
	fluid = {
		antimatter = {icon = "__Nexus-Graphics__/graphics/items/antimatter.png", icon_size = 64},
	},
	tree = {
		["artificial-maraxsis-polylplast"] = {icons = {{icon = maraxsis_slipstack, icon_size = 64,
			tint = {r = 1, g = 1, b = 1, a = 1}}}},
	},
	technology = {
		["test-source-uv-turret"] = {icons = {{icon = "old-uv-turret.png", icon_size = 64}}},
	},
	recipe = {
		["usnr_aperture_control_test-copper-plate"] = {icons = {
			{icon = "old-copper.png", icon_size = 64, scale = 0.35, shift = {8, 8}, draw_background = false},
			{icon = "usnr-overlay.png", icon_size = 64},
		}},
		antimatter = {icons = copy(antimatter_record.to)},
		["kr-burn-antimatter"] = {icons = {{icon = "__Nexus-Graphics__/graphics/items/antimatter.png", icon_size = 64}}},
		["fu_burn_bioluminescent-test-source-fuel_recipe"] = {icons = {{icon = "old-fuel.png", icon_size = 64}}},
		["item-bioluminescent-test-source-fuel-panglia_crushing"] = {icons = {{icon = "old-fuel.png", icon_size = 64}}},
		["fu_burn_bm-test-source-fuel_recipe"] = {icons = {{icon = "old-fuel.png", icon_size = 64}}},
		["kr-crush-uv-turret"] = {icons = {{icon = "__base__/graphics/icons/laser-turret.png", icon_size = 64}}},
		["kr-crush-ei-resonance-data"] = {icons = {{
			icon = "__exotic-space-industries-graphics-1__/graphics/items/simulation-data.png", icon_size = 128,
		}}},
		["bioluminescent-test-tinted-source"] = {icons = {{
			icon = "old-tinted.png", icon_size = 64, tint = {1, 1, 1, 1},
		}}},
		["bioluminescent-test-tint-fallback-source"] = {icons = {{
			icon = "old-tint-fallback.png", icon_size = 64, tint = {0.8, 0.9, 1, 1},
		}}},
		["yeet-item-test-x-mk2"] = {icons = {{icon = "old-x.png", icon_size = 64}}},
		["yeet-item-test-y-mk2"] = {icons = {{icon = "old-y.png", icon_size = 64}}},
		["yeet-item-test-tie-a-test-tie-b"] = {icons = {{icon = "old-tie.png", icon_size = 64}}},
	},
}
raw.item["test-x"] = {icons = copy(x_to)}
raw.item["test-x-mk2"] = {icons = {{icon = "another-mod-x.png", icon_size = 64}}}
raw.item["test-y"] = {icons = copy(y_to)}
raw.item["test-y-mk2"] = {icons = copy(y_mk2_to)}
raw.item["test-tie-a"] = {icons = copy(tie_a_to)}
raw.item["test-tie-b"] = {icons = copy(tie_b_to)}
rawset(_G, "data", {raw = raw})

local antimatter_fluid_before = copy(raw.fluid.antimatter)
local burn_before = copy(raw.recipe["kr-burn-antimatter"].icons)
local uv_technology_before = copy(raw.technology["test-source-uv-turret"].icons)
local group_member_before = copy(raw.module["overclocked-test-group-source"].icons)
local module = require("prototypes.ui.distinct_icons.derived")
local changed = module.data_final_fixes()
check(changed == 14, "the pass changes its eligible copies and legacy-module sources: " .. changed)

local iron_copy = raw.item["bioluminescent-test-source-iron"]
check(iron_copy.icons[1].icon == "new-iron.png" and iron_copy.icons[2].icon == "iron-mark.png"
	and iron_copy.icons[3].icon == "item-glow.png", "a bioluminescent item gets all source layers and keeps its glow")
local machine_copy = raw["assembling-machine"]["bioluminescent-test-source-iron"]
check(machine_copy.icons[1].icon == "new-iron.png" and machine_copy.icons[3].icon == "machine-glow.png",
	"a bioluminescent machine gets source layers and keeps its glow")
local beacon_copy = raw.beacon["harene-infused-test-source-gear"]
check(beacon_copy.icons[1].icon == "new-gear.png" and beacon_copy.icons[2].icon == "beacon-glow.png",
	"a Harene beacon follows its source item")
local overclocked = raw.module["overclocked-test-source-module"]
check(overclocked.icons[1].icon == "new-module.png" and overclocked.icons[2].icon == "module-glow.png",
	"an overclocked module follows its source item")
check(raw.recipe["kr-crush-uv-turret"].icons[1].icon == uv_turret_rule.icons()[1].icon,
	"a Krastorio crushing recipe follows the Terrapalus UV turret icon")
check(raw.recipe["kr-crush-ei-resonance-data"].icons[1].icon == resonance_data_rule.icons()[1].icon,
	"a Krastorio crushing recipe follows the ESI resonance data icon")
check(equal(raw.recipe["bioluminescent-test-tinted-source"].icons[1].tint, tinted_to[1].tint),
	"a target-layer tint takes priority over a white tint on the copied source layer")
check(equal(raw.recipe["bioluminescent-test-tint-fallback-source"].icons[1].tint, {0.8, 0.9, 1, 1}),
	"a copied source tint fills a target layer that has no tint")

local usnr = raw.recipe["usnr_aperture_control_test-copper-plate"]
check(usnr.icons[1].icon == "new-copper.png" and usnr.icons[2].icon == "copper-mark.png"
	and usnr.icons[1].draw_background == false and usnr.icons[2].draw_background == false
	and usnr.icons[3].icon == "usnr-overlay.png", "the whole USNR replacement keeps draw_background on every new layer")
check(raw.tree["artificial-maraxsis-polylplast"].icons[2].icon == "__base__/graphics/icons/concrete.png",
	"the longer artificial Maraxsis source supplies concrete before the shorter coral source")

check(raw.item["test-source-ironx"].icon == "old-iron.png", "a source name inside another word does not match")
check(raw.item["bm-mech-armor-mk2"].icon == mech_armor_icon, "the unlisted bm prefix is skipped")
check(raw.item["rabbasca-warp-cell-indicator-1"].icon == "old-warp.png", "Rabbasca indicators are skipped")
check(equal(raw.fluid.antimatter, antimatter_fluid_before)
	and equal(raw.recipe["kr-burn-antimatter"].icons, burn_before), "a recipe source does not update a fluid or its copy recipe")
check(equal(raw.technology["test-source-uv-turret"].icons, uv_technology_before),
	"an item source does not update a technology with the same name and source layers")
check(equal(raw.module["overclocked-test-group-source"].icons, group_member_before),
	"a group member in the keep list is left alone")
check(raw.recipe["yeet-item-test-x-mk2"].icons[1].icon == "old-x.png",
	"a copy stays unchanged when its most specific source has a foreign icon")
check(raw.recipe["yeet-item-test-y-mk2"].icons[1].icon == "new-y-mk2.png",
	"a copy uses the matching Mk2 source instead of the base source")
check(raw.recipe["yeet-item-test-tie-a-test-tie-b"].icons[1].icon == "new-tie-a.png",
	"equally specific sources use source_before order")

table.remove(keep_icons, #keep_icons)
local changed_without_keep = module.data_final_fixes()
check(changed_without_keep == 1 and raw.module["overclocked-test-group-source"].icons[1].icon == "new-group-b.png",
	"the keep-list fixture would change when it is removed from the list")
check(raw.recipe["fu_burn_bioluminescent-test-source-fuel_recipe"].icons[1].icon == "new-fuel.png",
	"a bioluminescent source family matches the fu_burn recipe template")
check(raw.recipe["item-bioluminescent-test-source-fuel-panglia_crushing"].icons[1].icon == "new-fuel.png",
	"a bioluminescent source family matches the item crushing template")
check(raw.recipe["fu_burn_bm-test-source-fuel_recipe"].icons[1].icon == "old-fuel.png",
	"an unlisted bm prefix is skipped")

local skipped_bm, skipped_rabbasca, skipped_bm_recipe = false, false, false
for _, line in ipairs(logs) do
	if line:match("^razi%-protocol: derived candidate skipped item bm%-mech%-armor%-mk2") then skipped_bm = true end
	if line:match("^razi%-protocol: derived candidate skipped item rabbasca%-warp%-cell%-indicator%-1") then skipped_rabbasca = true end
	if line:match("^razi%-protocol: derived candidate skipped recipe fu_burn_bm%-test%-source%-fuel_recipe") then skipped_bm_recipe = true end
end
check(skipped_bm and skipped_rabbasca and skipped_bm_recipe,
	"unlisted name and layer matches are logged as skipped candidates")

print("ok: derived icons changed 14 prototypes")
