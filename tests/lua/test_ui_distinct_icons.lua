---@diagnostic disable: missing-fields, need-check-nil, undefined-field
-- Distinct icons follow the source mods' chosen artwork and keep recipe overlays aligned.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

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
			["uv-turret-aoe"] = icon("__base__/graphics/icons/laser-turret.png", 64),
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
local recipes = world()
modules.data_updates()
for _, entry in ipairs({
	{"ske_plutonium_239", "__skewer_shattered_planet_assets__/graphics/icons/plutonium_239.png"},
	{"ske_uranium_233", "__skewer_shattered_planet_assets__/graphics/icons/uranium_233.png"},
}) do
	check(data.raw.item[entry[1]].icon == entry[2] and data.raw.item[entry[1]].icons == nil,
		"Skewer isotope icons stay unchanged when the mod is absent")
end

local uv_aoe = data.raw.item["uv-turret-aoe"]
check(uv_aoe.icon == nil and #uv_aoe.icons == 3, "the UV AOE item has a turret and two badge layers")
check(uv_aoe.icons[1].icon == "__razi-protocol__/graphics/icons/distinct/uv-turret.png"
	and uv_aoe.icons[1].icon_size == 128, "the UV turret uses its distinct icon")
check(uv_aoe.icons[2].icon == "__razi-protocol__/graphics/icons/distinct/outline-explosion.png"
	and uv_aoe.icons[2].icon_size == 72 and uv_aoe.icons[2].scale == 0.25
	and equal(uv_aoe.icons[2].shift, {8, 8}) and equal(uv_aoe.icons[2].tint, {0, 0, 0, 1}),
	"the explosion badge has its black outline and item placement")
check(uv_aoe.icons[3].icon == "__base__/graphics/icons/signal/signal-explosion.png"
	and uv_aoe.icons[3].scale == 0.25 and equal(uv_aoe.icons[3].shift, {8, 8}),
	"the explosion signal is layered above its outline")
check(data.raw.item["uv-turret-mk2"].icons ~= uv_aoe.icons
	and data.raw.item["uv-turret-mk2"].icons[1] ~= uv_aoe.icons[1],
	"each item gets a fresh icon list and layers")

local uv_tech = data.raw.technology["uv-turret-mk2"]
check(uv_tech.icon == nil and #uv_tech.icons == 2
	and uv_tech.icons[2].icon == "__base__/graphics/icons/signal/signal_2.png"
	and uv_tech.icons[2].scale == 0.75 and equal(uv_tech.icons[2].shift, {40, 40}),
	"the UV technology has an unoutlined number badge")
check(equal(data.raw["electric-turret"]["uv-spotlight"].icons, data.raw.item["uv-spotlight"].icons),
	"the spotlight entity uses the item icon")
check(data.raw.lamp["inhibitor-lamp"].icons[1].icon
	== "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png",
	"the inhibitor lamp entity uses the item's lamp icon")

local lamp_damage = data.raw.item["inhibitor-lamp-damage"]
check(lamp_damage.icons[1].icon == "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png"
	and equal(lamp_damage.icons[1].tint, {1, 0.8, 0.8, 1}), "the damage lamp keeps its tint")
check(lamp_damage.icons[2].icon == "__razi-protocol__/graphics/icons/distinct/outline-damage.png"
	and lamp_damage.icons[3].icon == "__base__/graphics/icons/signal/signal-damage.png",
	"the damage lamp has the outlined damage badge")
check(data.raw.item["ei-resonance-data"].icons[1].icon
	== "__razi-protocol__/graphics/icons/distinct/ei-resonance-data.png"
	and data.raw.item["ei-resonance-data"].icons[1].icon_size == 128,
	"resonance data uses the green card")

local foliax = data.raw.recipe["foliax-thruster"]
check(foliax.icons[2].icon == "__razi-protocol__/graphics/icons/distinct/outline-motor.png"
	and foliax.icons[2].icon_size == 142 and foliax.icons[2].scale == 0.125
	and foliax.icons[2].tint == nil, "the Foliax motor badge has a white outline")
local void_tech = data.raw.technology["void-disk-refining"]
check(void_tech.icons[2].icon == "__razi-protocol__/graphics/icons/distinct/outline-voidfluid.png"
	and void_tech.icons[2].icon_size == 282 and void_tech.icons[2].scale == 0.1875
	and equal(void_tech.icons[2].shift, {40, 40}), "the Void fluid badge uses technology placement")

local changed_count = #logs
modules.data_updates()
check(#logs == changed_count, "running data_updates twice is silent")

modules.data_final_fixes()
local uv_recycling = recipes["uv-turret-recycling"]
check(#uv_recycling.icons == 3 and uv_recycling.icons[1].icon == "recycling.png"
	and uv_recycling.icons[2].icon == "__razi-protocol__/graphics/icons/distinct/uv-turret.png"
	and uv_recycling.icons[2].scale == 0.2 and equal(uv_recycling.icons[2].shift, {0, 0})
	and uv_recycling.icons[3].icon == "recycling-top.png",
	"recycling keeps its outer layers and scales the new item icon")
local mk2_recycling = recipes["uv-turret-mk2-recycling"]
check(#mk2_recycling.icons == 4 and mk2_recycling.icons[2].icon
	== "__razi-protocol__/graphics/icons/distinct/uv-turret.png"
	and mk2_recycling.icons[2].scale == 0.2 and mk2_recycling.icons[3].icon
	== "__base__/graphics/icons/signal/signal_2.png" and mk2_recycling.icons[3].scale == 0.2
	and equal(mk2_recycling.icons[3].shift, {6.4, 6.4})
	and mk2_recycling.icons[4].icon == "recycling-top.png",
	"recycling replaces the old UV item layer with both new layers")
local shifted_macerating = recipes["uv-turret-mk2-macerating"]
check(equal(shifted_macerating.icons[2].shift, {2, 2})
	and equal(shifted_macerating.icons[3].shift, {8.4, 8.4}),
	"macerating supports named shifts and preserves the old layer offset")
check(recipes["uv-turret-aoe-macerating"].icons[2].icon
	== "__razi-protocol__/graphics/icons/distinct/uv-turret.png",
	"macerating recipes get the item icon")
check(recipes["inhibitor-lamp-mk2-recycling"].icons[3].icon
	== "__base__/graphics/icons/signal/signal_2.png", "a Krastorio2 recipe already using the new icon is skipped")
check(recipes["uv-turret-mk3-recycling"].icons[1].icon == "recycling.png",
	"a recipe without the old item icon is untouched")
check(recipes["ei-resonance-data-recycling"].icons[1].icon == "recycling.png"
	and #recipes["ei-resonance-data-recycling"].icons == 1,
	"a converted item does not change a recipe without its old icon layer")

local final_log_count = #logs
modules.data_final_fixes()
check(#logs == final_log_count, "running data_final_fixes twice is silent")

local derived_recipes = world()
modules.data_updates()
derived_recipes["uv-turret-recycling"].icons[2] = {
	icon = "__base__/graphics/icons/laser-turret.png",
	icon_size = 128,
	scale = 0.25,
	shift = {-4, 6},
	draw_background = false,
}
modules.data_final_fixes()
local derived_icon = derived_recipes["uv-turret-recycling"].icons[2]
check(derived_icon.scale == 0.25 and equal(derived_icon.shift, {-4, 6}),
	"a 128px source keeps exact scale and shift when deriving the UV turret icon")
check(derived_icon.draw_background == false, "derived layers keep draw_background=false")

-- A later mod's icon choice wins; derived recipes only follow items changed by this module.
logs = {}
set_mods()
local foreign_recipe = recipe_with_source("__base__/graphics/icons/laser-turret.png", nil, 0.4)
rawset(_G, "data", {raw = {
	item = {['uv-turret-mk2'] = icon("__another-mod__/icons/turret.png", 64)},
	recipe = {['uv-turret-mk2-recycling'] = foreign_recipe},
}})
modules.data_updates()
check(data.raw.item["uv-turret-mk2"].icon == "__another-mod__/icons/turret.png"
	and data.raw.item["uv-turret-mk2"].icons == nil, "a changed source icon is left alone")
check(#logs == 1 and logs[1] == "razi-protocol: distinct icons: skipped item uv-turret-mk2: icon changed",
	"a changed source icon is logged once")
modules.data_final_fixes()
check(foreign_recipe.icons[2].icon == "__base__/graphics/icons/laser-turret.png",
	"derived recipes ignore an item not changed by this module")

local isotope_recipes = world(true)
modules.data_updates()
for _, entry in ipairs({
	{"ske_plutonium_239", "__skewer_shattered_planet_assets__/graphics/icons/plutonium_239.png"},
	{"ske_uranium_233", "__skewer_shattered_planet_assets__/graphics/icons/uranium_233.png"},
}) do
	local item_prototype = data.raw.item[entry[1]]
	check(item_prototype.icon == nil and #item_prototype.icons == 3
		and item_prototype.icons[1].icon == entry[2]
		and item_prototype.icons[2].icon == "__razi-protocol__/graphics/icons/distinct/outline-isotope.png"
		and item_prototype.icons[2].icon_size == 72 and item_prototype.icons[2].scale == 0.25
		and equal(item_prototype.icons[2].shift, {8, 8})
		and item_prototype.icons[3].icon == "__skewer_shattered_planet_assets__/graphics/icons/isotope_seperation_facility.png",
		entry[1] .. " uses its source icon and the isotope facility badge")
end
modules.data_final_fixes()
for _, name in ipairs({"ske_plutonium_239", "ske_uranium_233"}) do
	for _, suffix in ipairs({"-recycling", "-macerating"}) do
		local recipe_prototype = isotope_recipes[name .. suffix]
		check(recipe_prototype.icons[3].icon == "__razi-protocol__/graphics/icons/distinct/outline-isotope.png"
			and recipe_prototype.icons[4].icon
			== "__skewer_shattered_planet_assets__/graphics/icons/isotope_seperation_facility.png",
			name .. suffix .. " inherits the item's isotope badge layers")
	end
end

-- Optional mods absent from the load are quiet and leave their prototypes alone.
logs = {}
rawset(_G, "mods", {})
local no_mod_item = icon("__base__/graphics/icons/laser-turret.png")
rawset(_G, "data", {raw = {item = {['uv-turret'] = no_mod_item}}})
modules.data_updates()
check(data.raw.item["uv-turret"].icon == "__base__/graphics/icons/laser-turret.png"
	and data.raw.item["uv-turret"].icons == nil and #logs == 0,
	"missing optional mods are silent")

print("ok")
