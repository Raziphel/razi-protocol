-- Generated from 06-final/layers.json and the p2-04 dump: final distinct icons.
-- from = icon fields in the p2-04 dump (omitted = the prototype had no own icon), to = approved layers.
---@class DistinctIconLayer
---@field icon string
---@field icon_size number?
---@field scale number?
---@field shift number[]?
---@field tint table?
---@field floating boolean?
---@field draw_background boolean?

---@class DistinctIconSource
---@field icon string?
---@field icon_size number?
---@field icons DistinctIconLayer[]?

---@class DistinctIconRecord
---@field type string
---@field name string
---@field why string
---@field from DistinctIconSource?
---@field to DistinctIconLayer[]

local M = {}

---@type DistinctIconRecord[]
M.records = {
	{type = "fluid", name = "ei-protium", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/protium.png", icon_size = 64},
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/fluids/protium.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/text-1-s6.png", icon_size = 64, scale = 0.203125, shift = {-11, -10}, tint = {1, 1, 1, 1}}}},
	{type = "fluid", name = "ei-deuterium", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/deuterium.png", icon_size = 64},
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/fluids/deuterium.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/text-2-s6.png", icon_size = 64, scale = 0.203125, shift = {-11, -10}, tint = {1, 1, 1, 1}}}},
	{type = "fluid", name = "ei-helium-3", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/helium-3.png", icon_size = 64},
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/fluids/helium-3.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/text-3-s6.png", icon_size = 64, scale = 0.203125, shift = {11, -10}, tint = {1, 1, 1, 1}}}},
	{type = "fluid", name = "ei-lithium-6", why = "round 1, digit moved top-right (artifact 3, variant B)",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/lithium-6.png", icon_size = 64},
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/fluids/lithium-6.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/text-6-s6.png", icon_size = 64, scale = 0.203125, shift = {11, -11}, tint = {1, 1, 1, 1}}}},
	{type = "fluid", name = "ei-lithium-7", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/lithium-7.png", icon_size = 64},
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/fluids/lithium-7.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/text-7-s6.png", icon_size = 64, scale = 0.203125, shift = {10, -9}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "ei-pure-iron", why = "round 1",
		from = {icon = "__base__/graphics/icons/iron-ore.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/washed-iron-blue.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "ei-pure-copper", why = "round 1",
		from = {icon = "__base__/graphics/icons/copper-ore.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/washed-copper-metal.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "fluid", name = "fu_hot_steam", why = "round 1",
		from = {icon = "__248k-Redux-graphics__/ressources/fluids/fu_hot_steam.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/steam-copper.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "fluid", name = "ei-dirty-water", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/dirty-water.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/dirty-water-esi.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "fluid", name = "ei-kerosene", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/kerosene.png", icon_size = 64},
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/fluids/kerosene.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-signal-fire.png", icon_size = 80, scale = 0.1875, shift = {9, -9}, tint = {1, 1, 1, 1}}, {icon = "__base__/graphics/icons/signal/signal-fire.png", icon_size = 64, scale = 0.1875, shift = {9, -9}, tint = {1, 1, 1, 1}}}},
	{type = "fluid", name = "carna-richwater", why = "round 1",
		from = {icon = "__carna_assets__/graphics/icons/fluid/richwater.png", icon_size = 64},
		to = {{icon = "__carna_assets__/graphics/icons/fluid/richwater.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-signal-fire.png", icon_size = 80, scale = 0.1875, shift = {9, -9}, tint = {1, 1, 1, 1}}, {icon = "__base__/graphics/icons/signal/signal-fire.png", icon_size = 64, scale = 0.1875, shift = {9, -9}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "fi_waste", why = "round 1",
		from = {icon = "__248k-Redux-graphics__/ressources/fission/fi_materials/fi_materials_waste.png", icon_size = 64},
		to = {{icon = "__248k-Redux-graphics__/ressources/fission/fi_materials/fi_materials_waste.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-signal-hourglass.png", icon_size = 80, scale = 0.1875, shift = {9, -9}, tint = {1, 1, 1, 1}}, {icon = "__base__/graphics/icons/signal/signal-hourglass.png", icon_size = 64, scale = 0.1875, shift = {9, -9}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "ei-bug-zapper", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/items/bug-zapper.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/bug-zapper-arc.png", icon_size = 256, scale = 0.125, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "atomar-separator", why = "round 1",
		from = {icon = "__Nexus-Graphics__/graphics/items/atomar-separator.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/atomar-native-lit.png", icon_size = 128, scale = 0.25, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "high-energy-crystal", why = "round 1",
		from = {icon = "__Nexus-Graphics__/graphics/items/high-energy-crystal.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/nexus-crystal-violet.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "fi_gold", why = "round 1",
		from = {icon = "__248k-Redux-graphics__/ressources/fission/fi_materials/fi_materials_gold.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/gold-blank.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "fu_charged_container", why = "round 1",
		from = {icon = "__248k-Redux-graphics__/ressources/fusion/fu_materials/fu_materials_charged_container.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/charged-container-aura.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "technology", name = "tellus-transport-belt-capacity-3", why = "round 1",
		from = {icons = {{icon = "__space-age__/graphics/technology/transport-belt-capacity.png", icon_size = 256}, {icon = "__core__/graphics/icons/technology/constants/constant-capacity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}}},
		to = {{icon = "__space-age__/graphics/technology/transport-belt-capacity.png", icon_size = 256, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__core__/graphics/icons/technology/constants/constant-capacity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, tint = {1, 1, 1, 1}, floating = true}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b1.png", icon_size = 64, scale = 0.875, shift = {40, -40}, tint = {1, 1, 1, 1}}}},
	{type = "technology", name = "nulla-transport-belt-capacity", why = "round 1",
		from = {icons = {{icon = "__space-age__/graphics/technology/transport-belt-capacity.png", icon_size = 256}, {icon = "__core__/graphics/icons/technology/constants/constant-capacity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}}},
		to = {{icon = "__space-age__/graphics/technology/transport-belt-capacity.png", icon_size = 256, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__core__/graphics/icons/technology/constants/constant-capacity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, tint = {1, 1, 1, 1}, floating = true}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b2.png", icon_size = 64, scale = 0.875, shift = {40, -40}, tint = {1, 1, 1, 1}}}},
	{type = "technology", name = "s2_transport-belt-capacity-vesta", why = "round 1",
		from = {icons = {{icon = "__space-age__/graphics/technology/transport-belt-capacity.png", icon_size = 256}, {icon = "__core__/graphics/icons/technology/constants/constant-capacity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}}},
		to = {{icon = "__space-age__/graphics/technology/transport-belt-capacity.png", icon_size = 256, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__core__/graphics/icons/technology/constants/constant-capacity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, tint = {1, 1, 1, 1}, floating = true}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b3.png", icon_size = 64, scale = 0.875, shift = {40, -40}, tint = {1, 1, 1, 1}}}},
	{type = "technology", name = "transport-belt-capacity-3-Secretas", why = "round 1",
		from = {icons = {{icon = "__space-age__/graphics/technology/transport-belt-capacity.png", icon_size = 256}, {icon = "__core__/graphics/icons/technology/constants/constant-capacity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}}},
		to = {{icon = "__space-age__/graphics/technology/transport-belt-capacity.png", icon_size = 256, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}, {icon = "__core__/graphics/icons/technology/constants/constant-capacity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, tint = {1, 1, 1, 1}, floating = true}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b4.png", icon_size = 64, scale = 0.875, shift = {40, -40}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "obsidiax-turbine", why = "round 1",
		from = {icon = "__cr-commons__/graphics/icons/obsidian-turbine.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/obsidian-turbine-graphite.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "high-energetic-photonen-fluid-canister", why = "round 1",
		from = {icon = "__Nexus-Graphics__/graphics/items/high-energetic-photonen-fluid-canister.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/nexus-photon-teal.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "ei-void-rift-generator", why = "round 1",
		from = {icon = "__exotic-space-industries-razi__/graphics/void_engine/items/void-engine.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/void-rift-generator.png", icon_size = 128, scale = 0.25, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "module", name = "speed-module-4-S", why = "round 1",
		from = {icon = "__secretas__/graphics/icons/speed-module-4.png", icon_size = 64},
		to = {{icon = "__secretas__/graphics/icons/speed-module-4.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b1.png", icon_size = 64, scale = 0.3125, shift = {11, -11}, tint = {1, 1, 1, 1}}}},
	{type = "module", name = "productivity-module-4-S", why = "round 1",
		from = {icon = "__secretas__/graphics/icons/productivity-module-4.png", icon_size = 64},
		to = {{icon = "__secretas__/graphics/icons/productivity-module-4.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b1.png", icon_size = 64, scale = 0.3125, shift = {11, -11}, tint = {1, 1, 1, 1}}}},
	{type = "module", name = "efficiency-module-4-S", why = "round 1",
		from = {icon = "__secretas__/graphics/icons/efficiency-module-4.png", icon_size = 64},
		to = {{icon = "__secretas__/graphics/icons/efficiency-module-4.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b1.png", icon_size = 64, scale = 0.3125, shift = {11, -11}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "ei-advanced-logistic-bot", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-2__/graphics/items/advanced-logistic-bot.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/hertz-mk2.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "ei-advanced-construction-bot", why = "round 1",
		from = {icon = "__exotic-space-industries-graphics-2__/graphics/items/advanced-construction-bot.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/tesla-mk2.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "technology", name = "linox-technology_adding-pipeline_samarium", why = "round 1",
		from = {icons = {{icon = "__space-exploration-graphics__/graphics/technology/radiator-blue.png", icon_size = 128}, {icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}}},
		to = {{icon = "__space-exploration-graphics__/graphics/technology/radiator-blue.png", icon_size = 128}, {icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}, {icon = "__linox__/graphics/icons/white-cube.png", icon_size = 64, scale = 1.125, shift = {36, -36}, tint = {0.8705882352941177, 0.9098039215686274, 0.4196078431372549, 1}}}},
	{type = "technology", name = "linox-technology_adding-pipeline_dysprosium", why = "round 1",
		from = {icons = {{icon = "__space-exploration-graphics__/graphics/technology/radiator-blue.png", icon_size = 128}, {icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}}},
		to = {{icon = "__space-exploration-graphics__/graphics/technology/radiator-blue.png", icon_size = 128}, {icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}, {icon = "__linox__/graphics/icons/white-powder.png", icon_size = 64, scale = 1.125, shift = {36, -36}, tint = {0.29411764705882354, 0.29411764705882354, 0, 1}}}},
	{type = "technology", name = "linox-technology_adding-pipeline_neodymium", why = "round 1",
		from = {icons = {{icon = "__space-exploration-graphics__/graphics/technology/radiator-blue.png", icon_size = 128}, {icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}}},
		to = {{icon = "__space-exploration-graphics__/graphics/technology/radiator-blue.png", icon_size = 128}, {icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}, {icon = "__Moshine__/graphics/icons/neodymium.png", icon_size = 64, scale = 1.125, shift = {36, -36}, tint = {1, 1, 1, 1}}}},
	{type = "technology", name = "linox-technology_adding-pipeline_erbium", why = "round 1",
		from = {icons = {{icon = "__space-exploration-graphics__/graphics/technology/radiator-blue.png", icon_size = 128}, {icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}}},
		to = {{icon = "__space-exploration-graphics__/graphics/technology/radiator-blue.png", icon_size = 128}, {icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png", icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true}, {icon = "__linox__/graphics/icons/white-powder.png", icon_size = 64, scale = 1.125, shift = {36, -36}, tint = {1, 0.6862745098039216, 0.8823529411764706, 1}}}},
	{type = "recipe", name = "ei-gold-ingot-pure-smelting", why = "round 1",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/gold-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/items/pure-gold-1.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-lead-ingot-pure-smelting", why = "round 1",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/lead-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/recipe-washed-lead-slate.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-cast-gold-ingot", why = "round 1",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/gold-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/molten-gold.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-cast-lead-ingot", why = "round 1",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/lead-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/molten-lead.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-cast-neodym-ingot", why = "round 1",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/neodym-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/fluids/molten-neodym.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-gold-ingot", why = "round 1",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/gold-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/items/gold-chunk.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-lead-ingot", why = "round 1",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/lead-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/items/lead-chunk.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-neodym-ingot", why = "round 1",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/neodym-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/items/neodym-chunk.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "technology", name = "razi-network-bond-linox-refining", why = "round 1",
		from = {icon = "__linox__/graphics/technology/rare-earth-refining.png", icon_size = 256},
		to = {{icon = "__linox__/graphics/icons/rare-earth-powder.png", icon_size = 64, scale = 2.4, shift = {14, 14}, tint = {1, 1, 1, 1}}, {icon = "__base__/graphics/icons/stone.png", icon_size = 64, scale = 1.0, shift = {-30, -30}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-gold-ingot-metalworks", why = "round 1, copy for metalworks",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/gold-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/items/gold-chunk.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-lead-ingot-metalworks", why = "round 1, copy for metalworks",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/lead-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/items/lead-chunk.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "ei-neodym-ingot-metalworks", why = "round 1, copy for metalworks",
		to = {{icon = "__exotic-space-industries-graphics-1__/graphics/items/neodym-ingot.png", icon_size = 64, scale = 0.390625, shift = {2, 5}, tint = {1, 1, 1, 1}}, {icon = "__exotic-space-industries-graphics-1__/graphics/items/neodym-chunk.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}, tint = {1, 1, 1, 1}}}},
	{type = "assembling-machine", name = "atomar-separator", why = "entity of approved item atomar-separator",
		from = {icon = "__Nexus-Graphics__/graphics/items/atomar-separator.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/atomar-native-lit.png", icon_size = 128, scale = 0.25, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "fusion-generator", name = "obsidiax-turbine", why = "entity of approved item obsidiax-turbine",
		from = {icon = "__cr-commons__/graphics/icons/obsidian-turbine.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/obsidian-turbine-graphite.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "logistic-robot", name = "ei-advanced-logistic-bot", why = "entity of approved item ei-advanced-logistic-bot",
		from = {icon = "__exotic-space-industries-graphics-2__/graphics/items/advanced-logistic-bot.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/hertz-mk2.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "construction-robot", name = "ei-advanced-construction-bot", why = "entity of approved item ei-advanced-construction-bot",
		from = {icon = "__exotic-space-industries-graphics-2__/graphics/items/advanced-construction-bot.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/tesla-mk2.png", icon_size = 64, scale = 0.5, shift = {0, 0}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "speed-module-4-S", why = "recipe of approved module 4α",
		from = {icon = "__secretas__/graphics/icons/speed-module-4.png", icon_size = 64},
		to = {{icon = "__secretas__/graphics/icons/speed-module-4.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b1.png", icon_size = 64, scale = 0.3125, shift = {11, -11}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "productivity-module-4-S", why = "recipe of approved module 4α",
		from = {icon = "__secretas__/graphics/icons/productivity-module-4.png", icon_size = 64},
		to = {{icon = "__secretas__/graphics/icons/productivity-module-4.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b1.png", icon_size = 64, scale = 0.3125, shift = {11, -11}, tint = {1, 1, 1, 1}}}},
	{type = "recipe", name = "efficiency-module-4-S", why = "recipe of approved module 4α",
		from = {icon = "__secretas__/graphics/icons/efficiency-module-4.png", icon_size = 64},
		to = {{icon = "__secretas__/graphics/icons/efficiency-module-4.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/greek-3b1.png", icon_size = 64, scale = 0.3125, shift = {11, -11}, tint = {1, 1, 1, 1}}}},
	{type = "item", name = "inhibitor-lamp-damage", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", icon_size = 64, tint = {1, 0.8, 0.8, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-damage.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-damage.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", icon_size = 64, tint = {1, 0.8, 0.8, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-damage.png", icon_size = 72, scale = 0.25, shift = {8, -8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-damage.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "item", name = "uv-turret-mk2", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_2.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_2.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "item", name = "uv-turret-mk3", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_3.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_3.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "item", name = "uv-turret-aoe", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-explosion.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-explosion.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-explosion.png", icon_size = 72, scale = 0.25, shift = {8, -8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-explosion.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "item", name = "uv-turret-chain", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-lightning.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-lightning.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-lightning.png", icon_size = 72, scale = 0.25, shift = {8, -8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-lightning.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "item", name = "uv-spotlight", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-snowflake.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-snowflake.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-snowflake.png", icon_size = 72, scale = 0.25, shift = {8, -8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-snowflake.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "item", name = "ske_uranium_233", why = "round 2: Skewer chunk, tiny chunk with halo top-right",
		from = {icons = {{icon = "__skewer_shattered_planet_assets__/graphics/icons/uranium_233.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-isotope.png", icon_size = 72, scale = 0.25, shift = {8, 8}}, {icon = "__skewer_shattered_planet_assets__/graphics/icons/isotope_seperation_facility.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__skewer_shattered_planet_assets__/graphics/icons/uranium_233.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/ske-uranium-233-tiny-mark.png", icon_size = 64, scale = 0.28125, shift = {9, -9}}}},
	{type = "item", name = "ske_plutonium_239", why = "round 2: Skewer chunk, tiny chunk with halo top-right",
		from = {icons = {{icon = "__skewer_shattered_planet_assets__/graphics/icons/plutonium_239.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-isotope.png", icon_size = 72, scale = 0.25, shift = {8, 8}}, {icon = "__skewer_shattered_planet_assets__/graphics/icons/isotope_seperation_facility.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__skewer_shattered_planet_assets__/graphics/icons/plutonium_239.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/ske-plutonium-239-tiny-mark.png", icon_size = 64, scale = 0.28125, shift = {9, -9}}}},
	{type = "lamp", name = "inhibitor-lamp-damage", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", icon_size = 64, tint = {1, 0.8, 0.8, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-damage.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-damage.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", icon_size = 64, tint = {1, 0.8, 0.8, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-damage.png", icon_size = 72, scale = 0.25, shift = {8, -8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-damage.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "electric-turret", name = "uv-spotlight", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-snowflake.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-snowflake.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-snowflake.png", icon_size = 72, scale = 0.25, shift = {8, -8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-snowflake.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "electric-turret", name = "uv-turret-mk2", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_2.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_2.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "electric-turret", name = "uv-turret-chain", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-lightning.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-lightning.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-lightning.png", icon_size = 72, scale = 0.25, shift = {8, -8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-lightning.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "electric-turret", name = "uv-turret-aoe", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-explosion.png", icon_size = 72, scale = 0.25, shift = {8, 8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-explosion.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-explosion.png", icon_size = 72, scale = 0.25, shift = {8, -8}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-explosion.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "electric-turret", name = "uv-turret-mk3", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_3.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_3.png", icon_size = 64, scale = 0.25, shift = {8, -8}}}},
	{type = "technology", name = "inhibitor-lamp-damage", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__terrapalus-updated__/graphics/technology/inhibitor-lamp.png", icon_size = 256, tint = {1, 0.8, 0.8, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-damage.png", icon_size = 72, scale = 0.75, shift = {40, 40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-damage.png", icon_size = 64, scale = 0.75, shift = {40, 40}}}},
		to = {{icon = "__terrapalus-updated__/graphics/technology/inhibitor-lamp.png", icon_size = 256, tint = {1, 0.8, 0.8, 1}}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-damage.png", icon_size = 72, scale = 0.75, shift = {40, -40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-damage.png", icon_size = 64, scale = 0.75, shift = {40, -40}}}},
	{type = "technology", name = "uv-turret-mk2", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_2.png", icon_size = 64, scale = 0.75, shift = {40, 40}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_2.png", icon_size = 64, scale = 0.75, shift = {40, -40}}}},
	{type = "technology", name = "uv-turret-mk3", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_3.png", icon_size = 64, scale = 0.75, shift = {40, 40}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__base__/graphics/icons/signal/signal_3.png", icon_size = 64, scale = 0.75, shift = {40, -40}}}},
	{type = "technology", name = "uv-turret-aoe", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-explosion.png", icon_size = 72, scale = 0.75, shift = {40, 40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-explosion.png", icon_size = 64, scale = 0.75, shift = {40, 40}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-explosion.png", icon_size = 72, scale = 0.75, shift = {40, -40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-explosion.png", icon_size = 64, scale = 0.75, shift = {40, -40}}}},
	{type = "technology", name = "uv-turret-chain", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-lightning.png", icon_size = 72, scale = 0.75, shift = {40, 40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-lightning.png", icon_size = 64, scale = 0.75, shift = {40, 40}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-lightning.png", icon_size = 72, scale = 0.75, shift = {40, -40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-lightning.png", icon_size = 64, scale = 0.75, shift = {40, -40}}}},
	{type = "technology", name = "uv-spotlight", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-snowflake.png", icon_size = 72, scale = 0.75, shift = {40, 40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-snowflake.png", icon_size = 64, scale = 0.75, shift = {40, 40}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/uv-turret.png", icon_size = 128}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-snowflake.png", icon_size = 72, scale = 0.75, shift = {40, -40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-snowflake.png", icon_size = 64, scale = 0.75, shift = {40, -40}}}},
	{type = "technology", name = "void-data-learning", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__VoidProcessing-Updated__/graphics/technology/void-data-disk_256.png", icon_size = 256}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-science.png", icon_size = 72, scale = 0.75, shift = {40, 40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-science-pack.png", icon_size = 64, scale = 0.75, shift = {40, 40}}}},
		to = {{icon = "__VoidProcessing-Updated__/graphics/technology/void-data-disk_256.png", icon_size = 256}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-science.png", icon_size = 72, scale = 0.75, shift = {40, -40}, tint = {0, 0, 0, 1}}, {icon = "__base__/graphics/icons/signal/signal-science-pack.png", icon_size = 64, scale = 0.75, shift = {40, -40}}}},
	{type = "technology", name = "void-disk-refining", why = "round 2: badge moved from bottom to top",
		from = {icons = {{icon = "__VoidProcessing-Updated__/graphics/technology/void-data-disk_256.png", icon_size = 256}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-voidfluid.png", icon_size = 282, scale = 0.1875, shift = {40, 40}}, {icon = "__VoidProcessing-Updated__/graphics/technology/semi-destabilized-void_256.png", icon_size = 256, scale = 0.1875, shift = {40, 40}}}},
		to = {{icon = "__VoidProcessing-Updated__/graphics/technology/void-data-disk_256.png", icon_size = 256}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-voidfluid.png", icon_size = 282, scale = 0.1875, shift = {40, -40}}, {icon = "__VoidProcessing-Updated__/graphics/technology/semi-destabilized-void_256.png", icon_size = 256, scale = 0.1875, shift = {40, -40}}}},
	{type = "item", name = "photon-stream-thruster", why = "round 2: violet flame (120x64 sheet with mipmaps, 4 mips)",
		from = {icons = {{icon = "__Nexus-Graphics__/graphics/items/photon-stream-thruster.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-omega.png", icon_size = 72, scale = 0.25, shift = {8, 8}}, {icon = "__Nexus-Graphics__/graphics/items/omega-alloy.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/photon-thruster-violet.png", icon_size = 64}}},
	{type = "thruster", name = "photon-stream-thruster", why = "round 2: violet flame (120x64 sheet with mipmaps, 4 mips)",
		from = {icon = "__Nexus-Graphics__/graphics/items/photon-stream-thruster.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/photon-thruster-violet.png", icon_size = 64}}},
	{type = "recipe", name = "photon-stream-thruster", why = "round 2: violet flame (120x64 sheet with mipmaps, 4 mips)",
		from = {icons = {{icon = "__space-age__/graphics/icons/thruster.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-omega.png", icon_size = 72, scale = 0.25, shift = {8, 8}}, {icon = "__Nexus-Graphics__/graphics/items/omega-alloy.png", icon_size = 64, scale = 0.25, shift = {8, 8}}}},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/photon-thruster-violet.png", icon_size = 64}}},
	{type = "recipe", name = "foliax-thruster", why = "round 2: original badge layers, size unchanged, shift {8,-8} for both badge layers",
		from = {icons = {{icon = "__space-age__/graphics/icons/thruster.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-motor.png", icon_size = 142, scale = 0.125, shift = {8, 8}}, {icon = "__cr-commons__/graphics/icons/motor.png", icon_size = 128, scale = 0.125, shift = {8, 8}}}},
		to = {{icon = "__space-age__/graphics/icons/thruster.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/outline-motor.png", icon_size = 142, scale = 0.125, shift = {8, -8}}, {icon = "__cr-commons__/graphics/icons/motor.png", icon_size = 128, scale = 0.125, shift = {8, -8}}}},
	{type = "technology", name = "ei-bug-zapper", why = "round 2: same arc as the item, full technology size (no scale)",
		from = {icon = "__exotic-space-industries-graphics-1__/graphics/other/bug-zapper.png", icon_size = 256},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/bug-zapper-arc.png", icon_size = 256}}},
	{type = "recipe", name = "geysergas-to-steam-space", why = "P91: product + water",
		from = {icon = "__carna_assets__/graphics/icons/geysergas-to-steam.png", icon_size = 64},
		to = {{icon = "__carna_assets__/graphics/icons/geysergas-to-steam.png", icon_size = 64, scale = 0.390625, shift = {2, 5}}, {icon = "__base__/graphics/icons/fluid/water.png", icon_size = 64, scale = 0.234375, shift = {-7, -7}}}},
	{type = "recipe", name = "geysergas-to-steam", why = "P91: product + coolant chunk",
		from = {icon = "__carna_assets__/graphics/icons/geysergas-to-steam.png", icon_size = 64},
		to = {{icon = "__carna_assets__/graphics/icons/geysergas-to-steam.png", icon_size = 64, scale = 0.390625, shift = {2, 5}}, {icon = "__carna_assets__/graphics/icons/item/intensecoolant_chunk.png", icon_size = 96, scale = 0.15625, shift = {-7, -7}}}},
	{type = "recipe", name = "ske_coal_synthesis", why = "P92: ×5 top-right (square 128 PNG)",
		from = {icon = "__space-age__/graphics/icons/coal-synthesis.png", icon_size = 64},
		to = {{icon = "__space-age__/graphics/icons/coal-synthesis.png", icon_size = 64}, {icon = "__razi-protocol__/graphics/icons/distinct/x5.png", icon_size = 128, scale = 0.14, shift = {6, -7}}}},
	{type = "recipe", name = "brain-vitallic-extraction", why = "P93: vitallic + brain",
		from = {icon = "__alchemy-khemia__/graphics/fluids/vitallic.png", icon_size = 128},
		to = {{icon = "__alchemy-khemia__/graphics/fluids/vitallic.png", icon_size = 128, scale = 0.1953125, shift = {2, 5}}, {icon = "__alchemy-khemia__/graphics/items/brain/brain.png", icon_size = 256, scale = 0.05859375, shift = {-7, -7}}}},
	{type = "recipe", name = "blood-vitallic-extraction", why = "P93: vitallic + blood sample",
		from = {icon = "__alchemy-khemia__/graphics/fluids/vitallic.png", icon_size = 128},
		to = {{icon = "__alchemy-khemia__/graphics/fluids/vitallic.png", icon_size = 128, scale = 0.1953125, shift = {2, 5}}, {icon = "__alchemy-khemia__/graphics/items/blood-sample/blood-sample.png", icon_size = 256, scale = 0.05859375, shift = {-7, -7}}}},
	{type = "recipe", name = "paracelsin-processing-units-from-nitric-acid", why = "P94: zinc solder mini top-right",
		from = {icon = "__Paracelsin-Graphics__/graphics/icons/paracelsin-processing-units-from-nitric-acid.png", icon_size = 64},
		to = {{icon = "__Paracelsin-Graphics__/graphics/icons/paracelsin-processing-units-from-nitric-acid.png", icon_size = 64}, {icon = "__Paracelsin-Graphics__/graphics/icons/zinc-solder.png", icon_size = 64, scale = 0.28125, shift = {9, -9}}}},
	{type = "item", name = "fe_resonance_shard", why = "artifact 3: hue +200°, saturation ×1.1",
		from = {icon = "__mferrari_graphics_pack_1__/graphics/entities/conduit/conduit-icon.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/resonance-shard-h200.png", icon_size = 64}}},
	{type = "beacon", name = "fe_resonance_shard", why = "artifact 3: hue +200°, saturation ×1.1",
		from = {icon = "__mferrari_graphics_pack_1__/graphics/entities/conduit/conduit-icon.png", icon_size = 64},
		to = {{icon = "__razi-protocol__/graphics/icons/distinct/resonance-shard-h200.png", icon_size = 64}}},

}

local function add_record(proto_type, name, why, from, to)
	local record = {type = proto_type, name = name, why = why, to = to}
	if from then record.from = from end
	M.records[#M.records + 1] = record
end

local function icon_layer(path, size, scale, shift, tint)
	local layer = {icon = path, icon_size = size}
	if scale then layer.scale = scale end
	if shift then layer.shift = shift end
	if tint then layer.tint = tint end
	return layer
end

local function add_item_and_entity(name, entity_type, from_path, to, why, item_size)
	local from = {icon = from_path, icon_size = item_size or 64}
	add_record("item", name, why, from, to)
	add_record(entity_type, name, why, from, to)
end

-- Round 3: put each ingredient or tier mark in an open corner.
local stage_badges = {
	[2] = "__base__/graphics/icons/signal/signal_2.png",
	[3] = "__base__/graphics/icons/signal/signal_3.png",
}

add_item_and_entity("ei-burner-quarry", "mining-drill",
	"__lignumis-assets__/graphics/icons/burner-mining-drill.png",
	{icon_layer("__lignumis-assets__/graphics/icons/burner-mining-drill.png", 64),
		icon_layer(stage_badges[2], 64, 0.25, {8, -8})},
	"round 3: move the quarry stone badge to the upper-right corner")

add_item_and_entity("ei-heat-steel-furnace", "assembling-machine",
	"__base__/graphics/icons/steel-furnace.png",
	{icon_layer("__base__/graphics/icons/steel-furnace.png", 64),
		icon_layer("__base__/graphics/icons/heat-pipe.png", 64, 0.28125, {9, -9})},
	"round 3: add the heat-pipe badge in the upper-right corner")

for _, entry in ipairs({
	{name = "armor-charging-station", badge = nil},
	{name = "armor-charging-station-mk2", badge = 2},
	{name = "armor-charging-station-mk3", badge = 3},
}) do
	local to = {
		icon_layer("__base__/graphics/icons/substation.png", 64),
		icon_layer("__base__/graphics/icons/power-armor.png", 64, 0.28125, {9, -9}),
	}
	if entry.badge then to[#to + 1] = icon_layer(stage_badges[entry.badge], 64, 0.25, {-8, -8}) end
	local why = "round 3: add the charging-station badge in the upper-right corner"
	if entry.badge then why = why .. " and move tier " .. entry.badge .. " to the upper-left corner" end
	add_item_and_entity(entry.name, "electric-energy-interface", "__base__/graphics/icons/substation.png", to, why)
end

local uv_battery_icon = "__terrapalus-updated__/graphics/icons/uv-battery.png"
for _, entry in ipairs({
	{name = "ultravium-battery-pack", number = 2},
	{name = "ultravium-power-cell", number = 3},
}) do
	local why = "round 4: add the Ultravium tier " .. entry.number .. " badge"
	local from = {icon = uv_battery_icon, icon_size = 64}
	local to = {
		icon_layer(uv_battery_icon, 64),
		icon_layer(stage_badges[entry.number], 64, 0.25, {8, -8}),
	}
	add_record("capsule", entry.name, why, from, to)
	add_record("recipe", entry.name, why .. " to the recipe", nil, to)
end

add_record("fluid", "ske_slurry_oxide", "round 3: use the oxide slurry icon",
	{icon = "__skewer_shattered_planet_assets__/graphics/icons/slurry_metallic.png", icon_size = 64},
	{icon_layer("__skewer_shattered_planet_assets__/graphics/icons/slurry_oxide.png", 64)})

add_record("recipe", "emotional-cracking", "round 3: use liquid hope as the cracking result",
	{icon = "__cubium__/graphics/icons/fluid/emotional-tar.png", icon_size = 64},
	{icon_layer("__cubium__/graphics/icons/fluid/liquid-hope.png", 64)})

for _, entry in ipairs({
	{name = "usnr_aperture_control_haronite-plate", icon = "__Krastorio2Assets__/icons/items/imersium-plate.png", tint = {0.7, 0.9, 1, 1}},
	{name = "usnr_aperture_control_vault-security-key", icon = "__Krastorio2Assets__/icons/cards/advanced-tech-card.png", tint = {0.4, 0.8, 0.9, 1}},
	{name = "usnr_aperture_control_vault-access-key", icon = "__Krastorio2Assets__/icons/cards/optimization-tech-card.png", tint = {0.8, 0.55, 1, 1}},
}) do
	local core = "__ultimateCore-5__/graphics/usnr/usnr_helion_core/usnr_helion_core_icon.png"
	local from = {icons = {
		icon_layer(core, 64),
		icon_layer(entry.icon, 64, 0.35, {8, 8}),
	}}
	from.icons[2].draw_background = false
	local product = icon_layer(entry.icon, 64, 0.35, {8, 8}, entry.tint)
	product.draw_background = false
	add_record("recipe", entry.name, "round 3: tint the aperture product layer from its item", from,
		{icon_layer(core, 64), product})
end

add_record("fluid", "ske_californium_251", "round 3: use the californium-251 icon with a pink halo",
	{icon = "__skewer_shattered_planet_assets__/graphics/icons/fluid_californium_250.png", icon_size = 64},
	{
		icon_layer("__razi-protocol__/graphics/icons/distinct/glow-pink.png", 64),
		icon_layer("__skewer_shattered_planet_assets__/graphics/icons/fluid_californium_251.png", 64),
	})

for _, entry in ipairs({
	{
		name = "k-cube-smelting",
		to = {
			icon_layer("__alchemy-khemia__/icons/volatite_crystal/crystal2.png", 128, 0.1953125, {2, 5}),
			icon_layer("__alchemy-khemia__/graphics/items/kausimatic-cube/cube.png", 128, 0.1171875, {-7, -7}),
		},
	},
	{
		name = "k-slag-smelting",
		to = {
			icon_layer("__alchemy-khemia__/graphics/items/kausimatic-cube/cube.png", 128, 0.1953125, {2, 5}),
			icon_layer("__alchemy-khemia__/graphics/items/kausimatic-cube/slag-1.png", 128, 0.1171875, {-7, -7}),
		},
	},
}) do
	add_record("recipe", entry.name, "round 3: product plus the input in the upper-left corner",
		{icon = "__alchemy-khemia__/graphics/items/kausimatic-cube/cube.png", icon_size = 128}, entry.to)
end

add_item_and_entity("ei-resonance-synthesizer", "assembling-machine",
	"__exotic-space-industries-graphics-1__/graphics/items/small-simulator.png",
	{icon_layer("__razi-protocol__/graphics/icons/distinct/resonance-synthesizer.png", 64)},
	"round 3: recolor the synthesizer screens green")

local plate_recipes = {
	{
		name = "ei-copper-ingot-pure-smelting", plate = "__Krastorio2Assets__/icons/items/copper-plate.png",
		input = "__razi-protocol__/graphics/icons/distinct/washed-copper-metal.png", input_size = 64,
		why = "round 3: copper plate plus purified copper",
	},
	{
		name = "copper-bacteria-raw", plate = "__Krastorio2Assets__/icons/items/copper-plate.png",
		input = "__cr-commons__/graphics/common/z-rock/rock-bacteria-3.png", input_tint = {0.855, 0.522, 0.31, 0.8},
		why = "round 3: copper plate plus raw copper bacteria",
	},
	{
		name = "copper-bacteria-basic", plate = "__Krastorio2Assets__/icons/items/copper-plate.png",
		input = "__cr-commons__/graphics/common/z-rock/rock-bacteria-3.png", input_tint = {0.855, 0.522, 0.31, 0.8}, badge = 1,
		why = "round 3: copper plate plus basic copper bacteria, tier 1",
	},
	{
		name = "copper-bacteria-mid", plate = "__Krastorio2Assets__/icons/items/copper-plate.png",
		input = "__cr-commons__/graphics/common/z-rock/rock-bacteria-3.png", input_tint = {0.855, 0.522, 0.31, 0.8}, badge = 2,
		why = "round 3: copper plate plus mid-tier copper bacteria, tier 2",
	},
	{
		name = "copper-bacteria-advanced", plate = "__Krastorio2Assets__/icons/items/copper-plate.png",
		input = "__cr-commons__/graphics/common/z-rock/rock-bacteria-3.png", input_tint = {0.855, 0.522, 0.31, 0.8}, badge = 3,
		why = "round 3: copper plate plus advanced copper bacteria, tier 3",
	},
	{
		name = "ei-cable-to-plates", plate = "__Krastorio2Assets__/icons/items/copper-plate.png",
		input = "__base__/graphics/icons/copper-cable.png", why = "round 3: copper plate plus the cable input",
	},
	{
		name = "ei-iron-ingot-pure-smelting", plate = "__Krastorio2Assets__/icons/items/iron-plate.png",
		input = "__razi-protocol__/graphics/icons/distinct/washed-iron-blue.png", input_size = 64,
		why = "round 3: iron plate plus purified iron",
	},
	{
		name = "iron-bacteria-raw", plate = "__Krastorio2Assets__/icons/items/iron-plate.png",
		input = "__cr-commons__/graphics/common/z-rock/rock-bacteria-3.png", input_tint = {0.365, 0.655, 0.8, 0.8},
		why = "round 3: iron plate plus raw iron bacteria",
	},
	{
		name = "iron-bacteria-basic", plate = "__Krastorio2Assets__/icons/items/iron-plate.png",
		input = "__cr-commons__/graphics/common/z-rock/rock-bacteria-3.png", input_tint = {0.365, 0.655, 0.8, 0.8}, badge = 1,
		why = "round 3: iron plate plus basic iron bacteria, tier 1",
	},
	{
		name = "iron-bacteria-mid", plate = "__Krastorio2Assets__/icons/items/iron-plate.png",
		input = "__cr-commons__/graphics/common/z-rock/rock-bacteria-3.png", input_tint = {0.365, 0.655, 0.8, 0.8}, badge = 2,
		why = "round 3: iron plate plus mid-tier iron bacteria, tier 2",
	},
	{
		name = "iron-bacteria-advanced", plate = "__Krastorio2Assets__/icons/items/iron-plate.png",
		input = "__cr-commons__/graphics/common/z-rock/rock-bacteria-3.png", input_tint = {0.365, 0.655, 0.8, 0.8}, badge = 3,
		why = "round 3: iron plate plus advanced iron bacteria, tier 3",
	},
	{
		name = "ei-gear-to-plates", plate = "__Krastorio2Assets__/icons/items/iron-plate.png",
		input = "__Krastorio2Assets__/icons/items/iron-gear-wheel.png", why = "round 3: iron plate plus the gear input",
	},
}

for _, entry in ipairs(plate_recipes) do
	local layers = {
		icon_layer(entry.plate, 64, 0.390625, {2, 5}),
		icon_layer(entry.input, entry.input_size or 64, 0.234375, {-7, -7}, entry.input_tint),
	}
	if entry.badge then layers[#layers + 1] = icon_layer("__base__/graphics/icons/signal/signal_" .. entry.badge .. ".png", 64, 0.25, {8, -8}) end
	add_record("recipe", entry.name, entry.why, nil, layers)
end

local water_recipes = {
	{name = "dilute-acid-neutralization", input = "__corrundum__/graphics/icons/fluid/sulfuric-acid-dilute.png", why = "round 3: water plus diluted sulfuric acid"},
	{name = "sulfur-reduction", input = "__corrundum__/graphics/icons/fluid/sulfur-dioxide.png", why = "round 3: water plus sulfur dioxide"},
	{name = "hydrogen-sulfide-combustion", input = "__castra-prime-assets__/graphics/icons/fluid/hydrogen-sulfide.png", why = "round 3: water plus hydrogen sulfide"},
	{name = "obsidiax-steam-waste", input = "__cr-commons__/graphics/icons/fluid/dirty-water.png", why = "round 3: water plus Obsidiax steam waste"},
}
add_record("recipe", "hot-water-to-steam", "round 3: use the steam icon for the steam result",
	{icon = "__base__/graphics/icons/fluid/water.png", icon_size = 64},
	{icon_layer("__base__/graphics/icons/fluid/steam.png", 64)})
for _, entry in ipairs(water_recipes) do
	local from = nil
	if entry.name ~= "obsidiax-steam-waste" then
		from = {icon = "__base__/graphics/icons/fluid/water.png", icon_size = 64}
	end
	add_record("recipe", entry.name, entry.why, from, {
		icon_layer("__base__/graphics/icons/fluid/water.png", 64, 0.390625, {2, 5}),
		icon_layer(entry.input, 64, 0.234375, {-7, -7}),
	})
end

for _, entry in ipairs({
	{"gr_magnet_tanker", "__248k-Redux-train-graphics__/ressources/gr_magnet_train/gr_magnet_train_wagon_item.png"},
	{"gr_magnet_tanker_pre", "__248k-Redux-train-graphics__/ressources/gr_magnet_train/gr_magnet_train_wagon_pre_item.png"},
}) do
	local tint = {0.5, 0.68, 1, 1}
	local from = {icon = entry[2], icon_size = 64}
	local to = {icon_layer(entry[2], 64)}
	to[1].tint = tint
	add_record("item-with-entity-data", entry[1], "round 3: tint the tanker blue and remove the fluid drop", from, to)
	add_record("fluid-wagon", entry[1], "round 3: tint the tanker blue and remove the fluid drop", from, to)
end

for _, entry in ipairs({
	{name = "inhibitor-lamp-mk2", number = 2, item = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", technology = "__terrapalus-updated__/graphics/technology/inhibitor-lamp.png"},
	{name = "inhibitor-lamp-mk3", number = 3, item = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", technology = "__terrapalus-updated__/graphics/technology/inhibitor-lamp.png"},
}) do
	local signal = "__base__/graphics/icons/signal/signal_" .. entry.number .. ".png"
	local item_from = {icon = entry.item, icon_size = 64}
	local lamp_from = {icon = "__base__/graphics/icons/small-lamp.png", icon_size = 64}
	local technology_from = {icon = entry.technology, icon_size = 256}
	local new_item = {icon_layer(entry.item, 64), icon_layer(signal, 64, 0.25, {8, -8})}
	local new_technology = {icon_layer(entry.technology, 256), icon_layer(signal, 64, 0.75, {40, -40})}
	local why = "round 3: move tier " .. entry.number .. " to the upper-right corner"
	add_record("item", entry.name, why, item_from, new_item)
	add_record("lamp", entry.name, why, lamp_from, new_item)
	add_record("technology", entry.name, why, technology_from, new_technology)
end

---@param record DistinctIconRecord
---@param alternatives table<string, DistinctIconSource>?
---@return string?
local function missing_icon_mod(record, alternatives)
	---@param path string?
	---@return string?
	local function missing_mod(path)
		local mod_name = path and path:match("^__([^/]+)__/")
		if mod_name and mod_name ~= "core" and (not mods or mods[mod_name] == nil) then
			return mod_name
		end
	end

	for _, layer in ipairs(record.to) do
		local mod_name = missing_mod(layer.icon)
		if mod_name then return mod_name end
	end

	local alternative = alternatives and alternatives[record.type .. "/" .. record.name]
	if alternative then
		local mod_name = missing_mod(alternative.icon)
		if mod_name then return mod_name end
		for _, layer in ipairs(alternative.icons or {}) do
			mod_name = missing_mod(layer.icon)
			if mod_name then return mod_name end
		end
	end
end

---@param records DistinctIconRecord[]
---@param alternatives table<string, DistinctIconSource>?
function M.apply(records, alternatives)
	local rules = require("prototypes.ui.distinct_icons.rules")
	local applied, skipped = 0, 0
	for _, record in ipairs(records) do
		local prototypes = data.raw[record.type]
		local prototype = prototypes and prototypes[record.name]
		local matches = false
		local missing_mod = prototype and missing_icon_mod(record, alternatives)
		if prototype and not missing_mod then
			local current = {icon = prototype.icon, icon_size = prototype.icon_size, icons = prototype.icons}
			local expected_size = record.type == "technology" and 256 or 64
			if record.from == nil then
				matches = prototype.icon == nil and prototype.icons == nil
			else
				matches = rules.same_icons(current, record.from, expected_size)
			end
			if not matches and alternatives then
				matches = rules.same_icons(current, alternatives[record.type .. "/" .. record.name], expected_size)
			end
		end
		if missing_mod then
			skipped = skipped + 1
			log("razi-protocol: distinct icon skipped " .. record.type .. " " .. record.name .. ": needs mod " .. missing_mod)
		elseif matches then
			local icons = {}
			for _, layer in ipairs(record.to) do icons[#icons + 1] = rules.copy_layer(layer) end
			prototype.icons = icons
			prototype.icon = nil
			prototype.icon_size = nil
			applied = applied + 1
			log("razi: final icon " .. record.type .. " " .. record.name .. " changed")
		else
			skipped = skipped + 1
			log("razi-protocol: final icons skipped " .. record.type .. " " .. record.name .. (prototype and ": icon changed" or ": prototype missing"))
		end
	end
	log("razi-protocol: final icons applied " .. applied .. ", skipped " .. skipped)
end

---@param alternatives table<string, DistinctIconSource>?
function M.data_final_fixes(alternatives)
	M.apply(M.records, alternatives)
end

return M
