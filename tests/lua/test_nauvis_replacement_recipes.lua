package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function same_list(actual, expected)
	if not actual or #actual ~= #expected then
		return false
	end
	for index, value in ipairs(expected) do
		if actual[index] ~= value then
			return false
		end
	end
	return true
end

local function has_unlock(technology, recipe_name)
	for _, effect in pairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
			return true
		end
	end
	return false
end

local function make_world(options)
	options = options or {}
	local zircon_unit = { count = 30, ingredients = { { "automation-science-pack", 1 } }, time = 10 }
	local graphite_unit = { count = 40, ingredients = { { "automation-science-pack", 1 } }, time = 12 }
	local water_unit = { count = 50, ingredients = { { "chemical-science-pack", 1 } }, time = 30 }
	local water_prerequisites = { "chemical-science-pack" }
	local raw = {
		["recipe-category"] = {
			["advanced-crafting"] = { type = "recipe-category", name = "advanced-crafting" },
			chemistry = { type = "recipe-category", name = "chemistry" },
		},
		item = {
			zircon = { icon = "zircon.png", icon_size = 128, subgroup = "raw-resource", order = "t-c-a" },
			["kr-sand"] = { icon = "sand.png", subgroup = "raw-resource", order = "a[sand]" },
			graphite = { icon = "graphite.png", subgroup = "raw-material", order = "d[graphite]" },
			["kr-coke"] = { icon = "coke.png", subgroup = "raw-material", order = "a1[coke]" },
		},
		fluid = {
			["kr-mineral-water"] = { icon = "mineral-water.png", subgroup = "fluid", order = "ya01[kr-mineral-water]" },
			water = { icon = "water.png" },
		},
		recipe = {},
		technology = {
			["zirconia-processing"] = {
				name = "zirconia-processing",
				research_trigger = { type = "mine-entity", entities = { "zircon" } },
				unit = zircon_unit,
				prerequisites = { "old-zircon-prerequisite" },
				effects = { { type = "unlock-recipe", recipe = "zirconia" } },
			},
			["kr-stone-processing"] = { name = "kr-stone-processing", prerequisites = { "kr-crusher" } },
			["graphite-processing"] = {
				name = "graphite-processing",
				research_trigger = { type = "mine-entity", entities = { "graphite" } },
				unit = graphite_unit,
				prerequisites = { "fluid-mining", "electric-mining-drill" },
				effects = { { type = "unlock-recipe", recipe = "graphite" } },
			},
			["steel-processing"] = { name = "steel-processing", prerequisites = { "automation-science-pack" } },
			["kr-mineral-water-gathering"] = {
				name = "kr-mineral-water-gathering",
				unit = water_unit,
				prerequisites = water_prerequisites,
				effects = { { type = "nothing", effect_description = { "technology-effect-description.kr-mineral-water-gathering" } } },
			},
		},
	}
	if options.no_sand then
		raw.item["kr-sand"] = nil
	end
	if options.no_coke then
		raw.item["kr-coke"] = nil
	end
	if options.no_zircon then
		raw.item.zircon = nil
	end
	if options.no_graphite then
		raw.item.graphite = nil
	end
	if options.no_mineral_water then
		raw.fluid["kr-mineral-water"] = nil
	end
	if options.no_advanced_crafting then
		raw["recipe-category"]["advanced-crafting"] = nil
	end
	if options.no_chemistry then
		raw["recipe-category"].chemistry = nil
	end
	if options.no_zirconia_technology then
		raw.technology["zirconia-processing"] = nil
	end
	if options.no_stone_technology then
		raw.technology["kr-stone-processing"] = nil
	end
	if options.no_graphite_technology then
		raw.technology["graphite-processing"] = nil
	end
	if options.no_steel_technology then
		raw.technology["steel-processing"] = nil
	end
	if options.no_mineral_water_technology then
		raw.technology["kr-mineral-water-gathering"] = nil
	end
	if options.icons then
		local zircon_item = raw.item.zircon
		local sand_item = raw.item["kr-sand"]
		if zircon_item and sand_item then
			zircon_item.icons = {
				{ icon = "zircon-layer.png", icon_size = 128, scale = 0.5, tint = { 1, 0.5, 0.5 } },
				{ icon = "zircon-mark.png" },
			}
			sand_item.icons = { { icon = "sand-layer.png" } }
		end
	end
	if options.graphite_cycle then
		local steel_technology = raw.technology["steel-processing"]
		if steel_technology then
			steel_technology.prerequisites = { "steel-intermediate" }
			raw.technology["steel-intermediate"] = {
				name = "steel-intermediate",
				prerequisites = { "graphite-processing" },
			}
		end
	end
	if options.existing_recipes then
		raw.recipe["razi-zircon-from-sand"] = { type = "recipe", name = "razi-zircon-from-sand" }
		raw.recipe["razi-graphite-from-coke"] = { type = "recipe", name = "razi-graphite-from-coke" }
		raw.recipe["razi-mineral-water"] = { type = "recipe", name = "razi-mineral-water" }
	end
	if options.extra_trigger_fields then
		local zircon_technology = raw.technology["zirconia-processing"]
		local graphite_technology = raw.technology["graphite-processing"]
		if zircon_technology and graphite_technology then
			zircon_technology.research_trigger = {
				type = "craft-item",
				item = "kr-sand",
				count = 5,
			}
			graphite_technology.research_trigger = {
				type = "craft-item",
				item = "kr-coke",
				count = 2,
			}
		end
	end

	local mods = { bzzirconium = "2.1.14", bzcarbon = "2.0.23" }
	if options.no_bzzirconium then
		mods.bzzirconium = nil
	end
	if options.no_bzcarbon then
		mods.bzcarbon = nil
	end
	local logs = {}
	local extend_calls = 0
	rawset(_G, "data", {
		raw = raw,
		extend = function(_, prototypes)
			extend_calls = extend_calls + 1
			for _, prototype in ipairs(prototypes) do
				local collection = prototype.type == "recipe" and raw.recipe or raw[prototype.type]
				check(collection[prototype.name] == nil, "fixture rejects duplicate prototype " .. prototype.name)
				collection[prototype.name] = prototype
			end
		end,
	})
	rawset(_G, "mods", mods)
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	return {
		raw = raw,
		logs = logs,
		mods = mods,
		get_extend_calls = function()
			return extend_calls
		end,
		zircon_unit = zircon_unit,
		graphite_unit = graphite_unit,
		water_unit = water_unit,
		water_prerequisites = water_prerequisites,
	}
end

local zircon = require("prototypes.compatibility.bzzirconium.zircon_from_sand")
local graphite = require("prototypes.compatibility.bzcarbon.graphite_from_coke")
local mineral_water = require("prototypes.compatibility.Krastorio2-spaced-out.mineral_water_recipe")

local world = make_world()
zircon.data_final_fixes()
graphite.data_final_fixes()
mineral_water.data_final_fixes()

local zircon_recipe = world.raw.recipe["razi-zircon-from-sand"]
check(zircon_recipe and same_list(zircon_recipe.categories, { "advanced-crafting" })
	and zircon_recipe.energy_required == 2 and zircon_recipe.enabled == false
	and zircon_recipe.allow_productivity == false and zircon_recipe.maximum_productivity == 0
	and zircon_recipe.auto_recycle == false,
	"the zircon fallback uses the planned category and recipe flags, machine productivity included")
check(zircon_recipe.ingredients[1].type == "item" and zircon_recipe.ingredients[1].name == "kr-sand"
	and zircon_recipe.ingredients[1].amount == 6 and zircon_recipe.results[1].type == "item"
	and zircon_recipe.results[1].name == "zircon" and zircon_recipe.results[1].amount == 1,
	"the zircon fallback converts six sand into one zircon")
check(zircon_recipe.localised_name[1] == "item-name.zircon" and zircon_recipe.subgroup == "raw-resource"
	and zircon_recipe.order == "t-c-a-b[razi-sand]", "the zircon fallback follows the product name and order")
check(#zircon_recipe.icons == 2 and zircon_recipe.icons[1].icon == "zircon.png"
	and zircon_recipe.icons[1].icon_size == 128 and zircon_recipe.icons[1].scale == 0.25
	and zircon_recipe.icons[2].icon == "sand.png" and zircon_recipe.icons[2].icon_size == 64
	and zircon_recipe.icons[2].scale == 0.25 and zircon_recipe.icons[2].shift[1] == -8
	and zircon_recipe.icons[2].shift[2] == -8,
	"the zircon recipe layers product and sand icons at the planned sizes")

local graphite_recipe = world.raw.recipe["razi-graphite-from-coke"]
check(graphite_recipe and same_list(graphite_recipe.categories, { "advanced-crafting" })
	and graphite_recipe.energy_required == 3.2 and graphite_recipe.enabled == false
	and graphite_recipe.allow_productivity == true and graphite_recipe.auto_recycle == false,
	"the graphite fallback uses the planned category and recipe flags")
check(graphite_recipe.ingredients[1].type == "item" and graphite_recipe.ingredients[1].name == "kr-coke"
	and graphite_recipe.ingredients[1].amount == 2 and graphite_recipe.results[1].type == "item"
	and graphite_recipe.results[1].name == "graphite" and graphite_recipe.results[1].amount == 1,
	"the graphite fallback converts two coke into one graphite")
check(graphite_recipe.localised_name[1] == "item-name.graphite" and graphite_recipe.subgroup == "raw-material"
	and graphite_recipe.order == "d[graphite]-b[razi-coke]" and #graphite_recipe.icons == 2
	and graphite_recipe.icons[1].scale == 0.5 and graphite_recipe.icons[2].shift[1] == -8,
	"the graphite fallback follows the product and coke icons")

local water_recipe = world.raw.recipe["razi-mineral-water"]
check(water_recipe and same_list(water_recipe.categories, { "chemistry" })
	and water_recipe.energy_required == 2 and water_recipe.enabled == false
	and water_recipe.allow_productivity == false and water_recipe.maximum_productivity == 0
	and water_recipe.auto_recycle == false and water_recipe.main_product == "kr-mineral-water",
	"the mineral-water fallback uses the planned category and recipe flags, machine productivity included")
check(water_recipe.ingredients[1].type == "fluid" and water_recipe.ingredients[1].name == "water"
	and water_recipe.ingredients[1].amount == 100 and water_recipe.ingredients[2].type == "item"
	and water_recipe.ingredients[2].name == "kr-sand" and water_recipe.ingredients[2].amount == 60
	and water_recipe.results[1].type == "fluid" and water_recipe.results[1].name == "kr-mineral-water"
	and water_recipe.results[1].amount == 100,
	"the mineral-water fallback costs more sand than the matter from its output can return through stone crushing")
check(water_recipe.localised_name[1] == "fluid-name.kr-mineral-water" and water_recipe.subgroup == "fluid"
	and water_recipe.order == "ya01[kr-mineral-water]-b[razi-sand]" and #water_recipe.icons == 2,
	"the mineral-water fallback follows the fluid name, order, and icon")

local zircon_technology = world.raw.technology["zirconia-processing"]
check(zircon_technology.research_trigger.type == "craft-item" and zircon_technology.research_trigger.item == "kr-sand"
	and zircon_technology.unit == nil and same_list(zircon_technology.prerequisites, { "kr-stone-processing" })
	and has_unlock(zircon_technology, "razi-zircon-from-sand"),
	"zirconia-processing follows sand and unlocks the replacement recipe")
local graphite_technology = world.raw.technology["graphite-processing"]
check(graphite_technology.research_trigger.type == "craft-item" and graphite_technology.research_trigger.item == "kr-coke"
	and graphite_technology.unit == nil and same_list(graphite_technology.prerequisites, { "steel-processing" })
	and has_unlock(graphite_technology, "razi-graphite-from-coke"),
	"graphite-processing follows coke and steel processing and unlocks the replacement recipe")
local water_technology = world.raw.technology["kr-mineral-water-gathering"]
check(water_technology.unit == world.water_unit and water_technology.prerequisites == world.water_prerequisites
	and water_technology.research_trigger == nil and has_unlock(water_technology, "razi-mineral-water"),
	"mineral-water gathering keeps its research and adds the replacement unlock")

local original_log_count = #world.logs
local original_extend_calls = world.get_extend_calls()
zircon.data_final_fixes()
graphite.data_final_fixes()
mineral_water.data_final_fixes()
check(#world.logs == original_log_count and world.get_extend_calls() == original_extend_calls,
	"repeated calls do not add recipes, unlocks, or logs")

world = make_world({ no_bzzirconium = true })
local old_zircon_trigger = world.raw.technology["zirconia-processing"].research_trigger
local old_zircon_prerequisites = world.raw.technology["zirconia-processing"].prerequisites
zircon.data_final_fixes()
check(world.raw.recipe["razi-zircon-from-sand"] == nil
	and world.raw.technology["zirconia-processing"].research_trigger == old_zircon_trigger
	and world.raw.technology["zirconia-processing"].prerequisites == old_zircon_prerequisites
	and #world.logs == 0 and world.get_extend_calls() == 0,
	"without bzzirconium the zircon recipe and technology stay untouched")

world = make_world({ no_bzcarbon = true })
local old_graphite_trigger = world.raw.technology["graphite-processing"].research_trigger
local old_graphite_prerequisites = world.raw.technology["graphite-processing"].prerequisites
graphite.data_final_fixes()
check(world.raw.recipe["razi-graphite-from-coke"] == nil
	and world.raw.technology["graphite-processing"].research_trigger == old_graphite_trigger
	and world.raw.technology["graphite-processing"].prerequisites == old_graphite_prerequisites
	and #world.logs == 0 and world.get_extend_calls() == 0,
	"without bzcarbon the graphite recipe and technology stay untouched")

world = make_world({ no_mineral_water = true })
local old_water_effects = world.raw.technology["kr-mineral-water-gathering"].effects
mineral_water.data_final_fixes()
check(world.raw.recipe["razi-mineral-water"] == nil
	and world.raw.technology["kr-mineral-water-gathering"].effects == old_water_effects
	and #world.logs == 0 and world.get_extend_calls() == 0,
	"without mineral water the recipe and technology stay untouched")

world = make_world({ no_sand = true })
local zircon_before_missing_sand = world.raw.technology["zirconia-processing"].research_trigger
local water_before_missing_sand = world.raw.technology["kr-mineral-water-gathering"].effects
zircon.data_final_fixes()
mineral_water.data_final_fixes()
check(world.raw.recipe["razi-zircon-from-sand"] == nil and world.raw.recipe["razi-mineral-water"] == nil
	and world.raw.technology["zirconia-processing"].research_trigger == zircon_before_missing_sand
	and world.raw.technology["kr-mineral-water-gathering"].effects == water_before_missing_sand
	and #world.logs == 0,
	"without sand both sand routes leave their technologies untouched")

world = make_world({ no_coke = true })
local graphite_before_missing_coke = world.raw.technology["graphite-processing"].research_trigger
graphite.data_final_fixes()
check(world.raw.recipe["razi-graphite-from-coke"] == nil
	and world.raw.technology["graphite-processing"].research_trigger == graphite_before_missing_coke
	and #world.logs == 0,
	"without coke the graphite recipe and technology stay untouched")

world = make_world({ extra_trigger_fields = true })
zircon.data_final_fixes()
graphite.data_final_fixes()
check(world.raw.technology["zirconia-processing"].research_trigger.count == nil
	and world.raw.technology["graphite-processing"].research_trigger.count == nil,
	"replacement triggers contain only the planned type and item")

world = make_world({ existing_recipes = true })
local existing_zircon_recipe = world.raw.recipe["razi-zircon-from-sand"]
local existing_graphite_recipe = world.raw.recipe["razi-graphite-from-coke"]
local existing_water_recipe = world.raw.recipe["razi-mineral-water"]
zircon.data_final_fixes()
graphite.data_final_fixes()
mineral_water.data_final_fixes()
check(world.get_extend_calls() == 0 and world.raw.recipe["razi-zircon-from-sand"] == existing_zircon_recipe
	and world.raw.recipe["razi-graphite-from-coke"] == existing_graphite_recipe
	and world.raw.recipe["razi-mineral-water"] == existing_water_recipe,
	"pre-existing recipes are not registered a second time")

world = make_world({ graphite_cycle = true })
local graphite_prerequisites = world.raw.technology["graphite-processing"].prerequisites
graphite.data_final_fixes()
check(same_list(world.raw.technology["graphite-processing"].prerequisites, graphite_prerequisites)
	and world.raw.recipe["razi-graphite-from-coke"] ~= nil
	and world.raw.technology["graphite-processing"].research_trigger.item == "kr-coke"
	and has_unlock(world.raw.technology["graphite-processing"], "razi-graphite-from-coke"),
	"a transitive steel dependency keeps graphite prerequisites while the recipe and trigger change")
local cycle_logged = false
for _, message in ipairs(world.logs) do
	if string.find(message, "steel-processing depends on graphite-processing", 1, true) then
		cycle_logged = true
	end
end
check(cycle_logged, "the skipped graphite prerequisite change is logged with its cycle reason")

world = make_world({ icons = true })
local source_product_icons = world.raw.item.zircon.icons
local source_sand_icons = world.raw.item["kr-sand"].icons
zircon.data_final_fixes()
zircon_recipe = world.raw.recipe["razi-zircon-from-sand"]
check(#zircon_recipe.icons == 3 and zircon_recipe.icons[1].icon_size == 128
	and zircon_recipe.icons[1].scale == 0.25 and zircon_recipe.icons[1].tint[2] == 0.5
	and zircon_recipe.icons[2].icon_size == 128 and zircon_recipe.icons[2].scale == 0.25
	and zircon_recipe.icons[3].icon_size == 64 and zircon_recipe.icons[3].scale == 0.25
	and zircon_recipe.icons[3].shift[1] == -8 and zircon_recipe.icons[3].shift[2] == -8,
	"prototype icon layers are copied with explicit sizes, scaled, and offset")
local zircon_item = world.raw.item.zircon
local sand_item = world.raw.item["kr-sand"]
if not source_product_icons or not source_sand_icons then
	error("the icon-layer fixture did not create source layers")
end
check(zircon_item.icons == source_product_icons and sand_item.icons == source_sand_icons
	and rawget(source_product_icons[1], "scale") == 0.5 and rawget(source_sand_icons[1], "shift") == nil,
	"building recipe icons does not mutate source prototype layers")

print("test_nauvis_replacement_recipes: ok")
