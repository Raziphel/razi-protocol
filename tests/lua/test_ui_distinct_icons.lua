---@diagnostic disable: missing-fields, need-check-nil, undefined-field
-- Distinct icons follow the source mods' chosen artwork and keep recipe overlays aligned.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end
local icon_rules = require("prototypes.ui.distinct_icons.rules")
check(icon_rules.same({1, 1, 1}, {1, 1, 1, 1}), "missing alpha defaults to one")
check(icon_rules.same({r = 1, g = 1, b = 1}, {1, 1, 1, 1}), "named colors without alpha match opaque arrays")
check(icon_rules.same_icons({icon = "same.png", tint = {1, 0.8705882352941177, 1}}, {icons = {{icon = "same.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 0.8705882352941178, 1}}}}, 64),
	"single icon defaults match normalized icon layers and tolerant tint")

local function equal(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not equal(value, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)
rawset(_G, "serpent", {line = function()
	return "icons"
end})

local function icon(icon_path, icon_size)
	return {icon = icon_path, icon_size = icon_size}
end

local function recipe_with_source(icon_path, icon_size, scale, shift)
	return {
		icons = {
			{icon = "recycling.png", icon_size = 64},
			{icon = icon_path, icon_size = icon_size, scale = scale, shift = shift},
			{icon = "recycling-top.png", icon_size = 64},
		},
	}
end

local function set_mods(with_skewer)
	rawset(_G, "mods", {
		["terrapalus-updated"] = "0.6.3",
		["exotic-space-industries-razi"] = "1.1.3",
		Nexus = "1.4.1",
		foliax = "3.0.13",
		["VoidProcessing-Updated"] = "2.3.0",
		skewer_shattered_planet = with_skewer and "1.0.42" or nil,
	})
end

local function world(with_skewer)
	logs = {}
	set_mods(with_skewer)
	local lamp_icons = {
		{icon = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", icon_size = 64, scale = 0.4},
		{icon = "__base__/graphics/icons/signal/signal_2.png", icon_size = 64, scale = 0.2, shift = {6.4, 6.4}},
	}
	local recipes = {
		["foliax-thruster"] = icon("__space-age__/graphics/icons/thruster.png", 64),
		["ske_plutonium_239-recycling"] = recipe_with_source(
			"__skewer_shattered_planet_assets__/graphics/icons/plutonium_239.png", 64, 0.4),
		["ske_plutonium_239-macerating"] = recipe_with_source(
			"__skewer_shattered_planet_assets__/graphics/icons/plutonium_239.png", 64, 0.4),
		["ske_uranium_233-recycling"] = recipe_with_source(
			"__skewer_shattered_planet_assets__/graphics/icons/uranium_233.png", 64, 0.4),
		["ske_uranium_233-macerating"] = recipe_with_source(
			"__skewer_shattered_planet_assets__/graphics/icons/uranium_233.png", 64, 0.4),
		["uv-turret-recycling"] = recipe_with_source(
			"__base__/graphics/icons/laser-turret.png", nil, 0.4),
		["uv-turret-mk2-recycling"] = recipe_with_source(
			"__base__/graphics/icons/laser-turret.png", nil, 0.4),
		["uv-turret-mk2-macerating"] = recipe_with_source(
			"__base__/graphics/icons/laser-turret.png", nil, 0.4, {x = 2, y = 2}),
		["uv-turret-aoe-macerating"] = recipe_with_source(
			"__base__/graphics/icons/laser-turret.png", nil, nil),
		["ei-resonance-data-recycling"] = {icons = {{icon = "recycling.png"}}},
		["inhibitor-lamp-mk2-recycling"] = {
			icons = {
				{icon = "recycling.png"},
				lamp_icons[1],
				lamp_icons[2],
				{icon = "recycling-top.png"},
			},
		},
		["uv-turret-mk3-recycling"] = {icons = {{icon = "recycling.png"}}},
	}
	rawset(_G, "data", {raw = {
		item = {
			["uv-turret"] = icon("__base__/graphics/icons/laser-turret.png"),
			["uv-turret-mk2"] = icon("__base__/graphics/icons/laser-turret.png"),
			["uv-turret-aoe"] = {icons = {
				{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128},
				{icon = "__razi-protocol__/graphics/icons/distinct/outline-explosion.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}},
				{icon = "__base__/graphics/icons/signal/signal-explosion.png", icon_size = 64, scale = 0.25, shift = {8, 8}},
			}},
			["uv-spotlight"] = icon("__base__/graphics/icons/laser-turret.png"),
			["inhibitor-lamp-mk2"] = icon(
				"__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", 64),
			["inhibitor-lamp-damage"] = icon(
				"__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", 64),
			["ei-resonance-data"] = icon(
				"__exotic-space-industries-graphics-1__/graphics/items/simulation-data.png", 128),
			["photon-stream-thruster"] = icon(
				"__Nexus-Graphics__/graphics/items/photon-stream-thruster.png"),
			ske_plutonium_239 = icon(
				"__skewer_shattered_planet_assets__/graphics/icons/plutonium_239.png"),
			ske_uranium_233 = icon(
				"__skewer_shattered_planet_assets__/graphics/icons/uranium_233.png"),
		},
		technology = {
			["uv-turret-mk2"] = icon("__base__/graphics/technology/laser-turret.png", 256),
			["void-disk-refining"] = icon(
				"__VoidProcessing-Updated__/graphics/technology/void-data-disk_256.png", 256),
		},
		["electric-turret"] = {
			["uv-spotlight"] = icon("__base__/graphics/icons/laser-turret.png"),
		},
		lamp = {
			["inhibitor-lamp"] = icon("__base__/graphics/icons/small-lamp.png"),
		},
		recipe = recipes,
	}})
	return recipes
end

local modules = require("prototypes.ui.distinct_icons.init")
world()
local final_icons = require("prototypes.ui.distinct_icons.final_icons")
local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, nested in pairs(value) do result[key] = copy(nested) end
	return result
end
-- Model the p2-04 source state for every table-owned prototype present in this fixture.
for _, record in ipairs(final_icons.records) do
	local prototypes = data.raw[record.type]
	local prototype = prototypes and prototypes[record.name]
	if prototype then
		prototype.icon = nil
		prototype.icon_size = nil
		prototype.icons = nil
		if record.from then
			prototype.icon = record.from.icon
			prototype.icon_size = record.from.icon_size
			prototype.icons = copy(record.from.icons)
		end
	end
end
modules.data_final_fixes()
for _, record in ipairs(final_icons.records) do
	local prototypes = data.raw[record.type]
	local prototype = prototypes and prototypes[record.name]
	if prototype then
		check(prototype.icon == nil and prototype.icon_size == nil and equal(prototype.icons, record.to),
			"table-owned " .. record.type .. " " .. record.name .. " receives final icons")
	end
end

local alternatives = require("prototypes.ui.distinct_icons.final_icons_alt")
data.raw.item["obsidiax-turbine"] = copy(alternatives["item/obsidiax-turbine"])
require("prototypes.ui.distinct_icons.final_icons").data_final_fixes(alternatives)
local obsidiax_expected
for _, record in ipairs(final_icons.records) do
	if record.type == "item" and record.name == "obsidiax-turbine" then obsidiax_expected = record.to end
end
check(equal(data.raw.item["obsidiax-turbine"].icons, obsidiax_expected), "alternative dump icons apply final layers")

local changed_count = #logs
modules.data_final_fixes()
local found_summary = false
for _, line in ipairs(logs) do
	if line:match("^razi%-protocol: final icons applied 0, skipped ") then found_summary = true end
end
check(#logs > changed_count and found_summary, "a second table pass logs skipped changed icons and its summary")

modules.data_final_fixes()

local final_log_count = #logs
modules.data_final_fixes()
check(#logs > final_log_count and logs[#logs]:match("^razi%-protocol: derived icons rebuilt "),
	"running data_final_fixes twice logs its empty rebuild summary")

-- A later mod's icon choice wins; derived recipes only follow items changed by this module.
logs = {}
set_mods()
local foreign_recipe = recipe_with_source("__base__/graphics/icons/laser-turret.png", nil, 0.4)
rawset(_G, "data", {raw = {
	item = {['uv-turret-mk2'] = icon("__another-mod__/icons/turret.png", 64)},
	recipe = {['uv-turret-mk2-recycling'] = foreign_recipe},
}})
modules.data_final_fixes()
check(data.raw.item["uv-turret-mk2"].icon == "__another-mod__/icons/turret.png"
	and data.raw.item["uv-turret-mk2"].icons == nil, "a changed source icon is left alone")
local skipped_uv = false
for _, line in ipairs(logs) do
	if line == "razi-protocol: final icons skipped item uv-turret-mk2: icon changed" then skipped_uv = true end
end
local found_skip_summary = false
for _, line in ipairs(logs) do
	if line:match("^razi%-protocol: final icons applied 0, skipped ") then found_skip_summary = true end
end
check(skipped_uv and found_skip_summary, "a changed source icon and the table summary are logged")
modules.data_final_fixes()
check(foreign_recipe.icons[2].icon == "__base__/graphics/icons/laser-turret.png",
	"derived recipes ignore an item not changed by this module")

world(true)
for _, record in ipairs(final_icons.records) do
	local prototypes = data.raw[record.type]
	local prototype = prototypes and prototypes[record.name]
	if prototype then
		prototype.icon, prototype.icon_size, prototype.icons = nil, nil, nil
		if record.from then
			prototype.icon, prototype.icon_size = record.from.icon, record.from.icon_size
			prototype.icons = copy(record.from.icons)
		end
	end
end
modules.data_final_fixes()
for _, name in ipairs({"ske_plutonium_239", "ske_uranium_233"}) do
	local proto = data.raw.item[name]
	local expected
	for _, record in ipairs(final_icons.records) do
		if record.type == "item" and record.name == name then expected = record.to end
	end
	check(proto.icon == nil and equal(proto.icons, expected), name .. " receives table icons")
end
modules.data_final_fixes()

-- Optional mods absent from the load are quiet and leave their prototypes alone.
logs = {}
rawset(_G, "mods", {})
local no_mod_item = icon("__base__/graphics/icons/laser-turret.png")
rawset(_G, "data", {raw = {item = {['uv-turret'] = no_mod_item}}})
modules.data_final_fixes()
check(data.raw.item["uv-turret"].icon == "__base__/graphics/icons/laser-turret.png"
	and data.raw.item["uv-turret"].icons == nil,
	"missing optional mods leave unrelated prototypes alone")

local sulfur_recipe = icon("__base__/graphics/icons/fluid/water.png", 64)
rawset(_G, "data", {raw = {recipe = { ["sulfur-reduction"] = sulfur_recipe }}})
modules.data_final_fixes()
check(sulfur_recipe.icon == "__base__/graphics/icons/fluid/water.png" and sulfur_recipe.icons == nil,
	"a recipe requiring Shchierbin's artwork is left alone without Shchierbin")

-- Derived recipe families replace the old source layer with all approved layers.
local derived_table = require("prototypes.ui.distinct_icons.final_icons")
derived_table.records[#derived_table.records + 1] = {
	type = "item", name = "test-derived-source", why = "test",
	from = {icon = "old-source.png", icon_size = 64},
	to = {{icon = "new-source.png", icon_size = 64}, {icon = "new-mark.png", icon_size = 64, scale = 0.2, shift = {4, -4}}},
}
derived_table.records[#derived_table.records + 1] = {
	type = "item", name = "test-derived-no-match", why = "test",
	from = {icon = "old-no-match.png", icon_size = 64},
	to = {{icon = "new-no-match.png", icon_size = 64}},
}
local barrel_record
for _, record in ipairs(derived_table.records) do
	if record.type == "fluid" and record.name == "ei-protium" then barrel_record = record end
end
check(barrel_record ~= nil, "the table contains the test fluid source")
local fluid_from = barrel_record.from.icon

local function derived_recipe()
	return {icons = {{icon = "frame.png", icon_size = 64}, {icon = "old-source.png", icon_size = 64, scale = 0.4, shift = {2, -2}, draw_background = false}, {icon = "process.png", icon_size = 64}}}
end
local recycling = derived_recipe()
local burning = derived_recipe()
local panglia = derived_recipe()
local composite_record = {
	type = "item", name = "test-derived-composite", why = "test",
	from = {icons = {
		{icon = "old-composite-base.png", icon_size = 64},
		{icon = "old-composite-mark.png", icon_size = 64, scale = 0.2, shift = {8, 8}},
	}},
	to = {
		{icon = "new-composite-base.png", icon_size = 64},
		{icon = "new-composite-mark.png", icon_size = 64, scale = 0.2, shift = {8, -8}},
	},
}
derived_table.records[#derived_table.records + 1] = composite_record
local composite = {icons = {
	{icon = "frame.png", icon_size = 64},
	{icon = "old-composite-base.png", icon_size = 64, scale = 0.4},
	{icon = "old-composite-mark.png", icon_size = 64, scale = 0.08, shift = {3.2, 3.2}},
	{icon = "process.png", icon_size = 64},
}}
local already_copy = {icons = {
	{icon = "frame.png", icon_size = 64},
	{icon = "new-source.png", icon_size = 64, scale = 0.4, shift = {2, -2}},
	{icon = "new-mark.png", icon_size = 64, scale = 0.08, shift = {3.6, -3.6}},
	{icon = "process.png", icon_size = 64},
}}
local icon_only_copy = {icon = "old-source.png", icon_size = 64}
local mismatched_icon_copy = {icon = "another-source.png", icon_size = 64}
local test_barrel = {icons = {{icon = fluid_from, icon_size = 64, scale = 0.5}}}
local burn_fluid = {icon = fluid_from, icon_size = 64}
local barrel_recycling = {icon = fluid_from, icon_size = 64}
local maraxsis_void = {icon = fluid_from, icon_size = 64}
local function derived_from(path)
	return {icons = {{icon = path, icon_size = 64}}}
end
local function derived_panglia_from(path)
	return {icons = {
		{icon = "__tenebris-prime__/graphics/icons/item-glow.png", icon_size = 64},
		{icon = path, icon_size = 64},
		{icon = "__panglia_planet__/graphics/icons/crushing_icon.png", icon_size = 64},
	}}
end
local quarry_icon = "__lignumis-assets__/graphics/icons/burner-mining-drill.png"
local furnace_icon = "__base__/graphics/icons/steel-furnace.png"
local simulator_icon = "__exotic-space-industries-graphics-1__/graphics/items/small-simulator.png"
local ears_recipes = {
	["bioluminescent-ei-burner-quarry-recycling"] = derived_from(quarry_icon),
	["bioluminescent-ei-burner-quarry-macerating"] = derived_from(quarry_icon),
	["fu_burn_bioluminescent-ei-burner-quarry_recipe"] = derived_from(quarry_icon),
	["yeet-item-bioluminescent-ei-burner-quarry"] = derived_from(quarry_icon),
	["item-bioluminescent-ei-burner-quarry-panglia_crushing"] = derived_panglia_from(quarry_icon),
	["bioluminescent-ei-heat-steel-furnace-recycling"] = derived_from(furnace_icon),
	["bioluminescent-ei-heat-steel-furnace-macerating"] = derived_from(furnace_icon),
	["fu_burn_bioluminescent-ei-heat-steel-furnace_recipe"] = derived_from(furnace_icon),
	["yeet-item-bioluminescent-ei-heat-steel-furnace"] = derived_from(furnace_icon),
	["item-bioluminescent-ei-heat-steel-furnace-panglia_crushing"] = derived_panglia_from(furnace_icon),
	["bioluminescent-ei-resonance-synthesizer-recycling"] = derived_from(simulator_icon),
	["bioluminescent-ei-resonance-synthesizer-macerating"] = derived_from(simulator_icon),
	["fu_burn_bioluminescent-ei-resonance-synthesizer_recipe"] = derived_from(simulator_icon),
	["yeet-item-bioluminescent-ei-resonance-synthesizer"] = derived_from(simulator_icon),
	["harene-infused-ei-resonance-synthesizer-recycling"] = derived_from(simulator_icon),
	["item-bioluminescent-ei-resonance-synthesizer-panglia_crushing"] = derived_panglia_from(simulator_icon),
	["usnr_aperture_control_ei-resonance-synthesizer"] = derived_from(simulator_icon),
}
local function final_item_icons(name)
	for _, record in ipairs(derived_table.records) do
		if record.type == "item" and record.name == name then return copy(record.to) end
	end
	return nil
end
rawset(_G, "data", {raw = {
	fluid = { [barrel_record.name] = {icons = copy(barrel_record.to)} },
	item = {
		["test-derived-source"] = {icons = {{icon = "new-source.png", icon_size = 64}, {icon = "new-mark.png", icon_size = 64, scale = 0.2, shift = {4, -4}}}},
		["test-derived-no-match"] = {icons = {{icon = "new-no-match.png", icon_size = 64}}},
		["test-derived-composite"] = {icons = copy(composite_record.to)},
		["ei-burner-quarry"] = {icons = final_item_icons("ei-burner-quarry")},
		["ei-heat-steel-furnace"] = {icons = final_item_icons("ei-heat-steel-furnace")},
		["ei-resonance-synthesizer"] = {icons = final_item_icons("ei-resonance-synthesizer")},
		[barrel_record.name .. "-barrel"] = test_barrel,
	},
	recipe = {
		["test-derived-source-recycling"] = recycling,
		["fu_burn_test-derived-source_recipe"] = burning,
		["item-test-derived-source-panglia_crushing"] = panglia,
		["test-derived-source-macerating"] = already_copy,
		["test-derived-source-arcane-infusion-normal"] = icon_only_copy,
		["test-derived-no-match-recycling"] = mismatched_icon_copy,
		["test-derived-composite-recycling"] = composite,
		["kr-burn-ei-protium"] = burn_fluid,
		["ei-protium-barrel-recycling"] = barrel_recycling,
		["maraxsis-fluid-void-ei-protium"] = maraxsis_void,
	},
}})
for name, recipe in pairs(ears_recipes) do
	data.raw.recipe[name] = {type = "recipe", name = name, icons = recipe.icons}
end
local alt_table = require("prototypes.ui.distinct_icons.final_icons_alt")
local alt_record = {}
for _, record in ipairs(derived_table.records) do
	if record.type == "item" and record.name == "obsidiax-turbine" then alt_record = record end
end
local alt_recipe = {icons = {{icon = alt_table["item/obsidiax-turbine"].icon, icon_size = 64}}}
data.raw.item["obsidiax-turbine"] = {icons = copy(alt_record.to)}
data.raw.recipe["yeet-item-obsidiax-turbine"] = alt_recipe
require("prototypes.ui.distinct_icons.derived").data_final_fixes()
for _, recipe in ipairs({recycling, burning, panglia}) do
	check(#recipe.icons == 4 and recipe.icons[1].icon == "frame.png"
		and recipe.icons[2].icon == "new-source.png" and recipe.icons[3].icon == "new-mark.png"
		and recipe.icons[4].icon == "process.png", "derived icon layers replace source and preserve process layers")
end
check(alt_recipe.icons[1].icon == alt_record.to[1].icon, "alternative from layers are recognized")
check(icon_only_copy.icon == nil and icon_only_copy.icon_size == nil and icon_only_copy.icons[2].icon == "new-mark.png",
	"single-icon derived prototypes become icon arrays")
check(mismatched_icon_copy.icon == "another-source.png" and mismatched_icon_copy.icons == nil,
	"a derived icon with a different source stays untouched")
check(#composite.icons == 4 and composite.icons[1].icon == "frame.png"
	and composite.icons[2].icon == "new-composite-base.png" and composite.icons[3].icon == "new-composite-mark.png"
	and composite.icons[4].icon == "process.png",
	"composite source layers are replaced together without leaving the old badge")
check(#test_barrel.icons == #barrel_record.to and test_barrel.icons[1].icon == barrel_record.to[1].icon
	and test_barrel.icons[2].icon == barrel_record.to[2].icon,
	"a table fluid barrel gets the final fluid layers")
for _, recipe in ipairs({burn_fluid, barrel_recycling, maraxsis_void}) do
	check(recipe.icon == nil and recipe.icons and recipe.icons[1].icon == barrel_record.to[1].icon,
		"fluid burn, barrel and void recipes receive the fluid's final layers")
end
local ears_targets = {
	["ei-burner-quarry"] = {"bioluminescent-ei-burner-quarry-recycling", "bioluminescent-ei-burner-quarry-macerating",
		"fu_burn_bioluminescent-ei-burner-quarry_recipe", "yeet-item-bioluminescent-ei-burner-quarry",
		"item-bioluminescent-ei-burner-quarry-panglia_crushing"},
	["ei-heat-steel-furnace"] = {"bioluminescent-ei-heat-steel-furnace-recycling", "bioluminescent-ei-heat-steel-furnace-macerating",
		"fu_burn_bioluminescent-ei-heat-steel-furnace_recipe", "yeet-item-bioluminescent-ei-heat-steel-furnace",
		"item-bioluminescent-ei-heat-steel-furnace-panglia_crushing"},
	["ei-resonance-synthesizer"] = {"bioluminescent-ei-resonance-synthesizer-recycling",
		"bioluminescent-ei-resonance-synthesizer-macerating", "fu_burn_bioluminescent-ei-resonance-synthesizer_recipe",
		"yeet-item-bioluminescent-ei-resonance-synthesizer", "harene-infused-ei-resonance-synthesizer-recycling",
		"item-bioluminescent-ei-resonance-synthesizer-panglia_crushing",
		"usnr_aperture_control_ei-resonance-synthesizer"},
}
for target_name, recipe_names in pairs(ears_targets) do
	local expected = final_item_icons(target_name)
	for _, recipe_name in ipairs(recipe_names) do
		local recipe = data.raw.recipe[recipe_name]
		local all_layers_found = true
		for _, expected_layer in ipairs(expected) do
			local found = false
			for _, layer in ipairs(recipe.icons or {}) do
				if layer.icon == expected_layer.icon then found = true end
			end
			all_layers_found = all_layers_found and found
		end
		check(all_layers_found, "E.A.R.S. " .. recipe_name .. " follows its source item's final icon layers")
		if recipe_name:match("^item%-bioluminescent%-") then
			check(recipe.icons[1].icon == "__tenebris-prime__/graphics/icons/item-glow.png"
				and recipe.icons[#recipe.icons].icon == "__panglia_planet__/graphics/icons/crushing_icon.png",
				"Panglia layers stay around the replaced E.A.R.S. item icon")
		end
	end
end
check(logs[#logs]:match("^razi%-protocol: derived icons rebuilt 27, already 1, skipped "), "derived summary counts rebuilt, ready, and skipped copies")

print("ok")
