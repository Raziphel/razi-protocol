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

local function set_mods(with_skewer, with_shchierbin)
	rawset(_G, "mods", {
		["terrapalus-updated"] = "0.6.3",
		["exotic-space-industries-razi"] = "1.1.3",
		base = "2.0.72",
		["space-age"] = "2.0.72",
		["space-exploration-graphics"] = "0.6.0",
		["razi-protocol"] = "3.0.0",
		Igrys = "1.5.41",
		linox = "1.0.0",
		corrundum = "1.0.51",
		shchierbin = with_shchierbin and "0.3.19" or nil,
		Nexus = "1.4.1",
		["Nexus-Graphics"] = "1.4.1",
		["cr-commons"] = "1.0.0",
		["248k-Redux-train-graphics"] = "2.1.53",
		foliax = "3.0.13",
		["VoidProcessing-Updated"] = "2.3.0",
		skewer_shattered_planet = with_skewer and "1.0.42" or nil,
		skewer_shattered_planet_assets = "1.0.42",
	})
end

local function world(with_skewer, with_shchierbin)
	logs = {}
	set_mods(with_skewer, with_shchierbin)
	local lamp_icon = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png"
	local uv_battery_icon = "__terrapalus-updated__/graphics/icons/uv-battery.png"
	local uv_core_icon = "__ultimateCore-5__/graphics/usnr/usnr_helion_core/usnr_helion_core_icon.png"
	local tanker_icons = {
		gr_magnet_tanker = "__248k-Redux-train-graphics__/ressources/gr_magnet_train/gr_magnet_train_wagon_item.png",
		gr_magnet_tanker_pre = "__248k-Redux-train-graphics__/ressources/gr_magnet_train/gr_magnet_train_wagon_pre_item.png",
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
		["inhibitor-lamp-mk2-recycling"] = recipe_with_source(lamp_icon, 64, 0.4),
		["sulfur-reduction"] = icon("__base__/graphics/icons/fluid/water.png", 64),
		["ultravium-battery-pack"] = {type = "recipe", name = "ultravium-battery-pack"},
		["ultravium-power-cell"] = {type = "recipe", name = "ultravium-power-cell"},
		["usnr_aperture_control_ultravium-battery"] = {icons = {
			{icon = uv_core_icon, icon_size = 64},
			{icon = uv_battery_icon, icon_size = 64, scale = 0.35, shift = {8, 8}, draw_background = false},
		}},
		["usnr_aperture_control_ultravium-battery-pack"] = {icons = {
			{icon = uv_core_icon, icon_size = 64},
			{icon = uv_battery_icon, icon_size = 64, scale = 0.35, shift = {8, 8}, draw_background = false},
		}},
		["usnr_aperture_control_ultravium-power-cell"] = {icons = {
			{icon = uv_core_icon, icon_size = 64},
			{icon = uv_battery_icon, icon_size = 64, scale = 0.35, shift = {8, 8}, draw_background = false},
		}},
		["uv-turret-mk3-recycling"] = {icons = {{icon = "recycling.png"}}},
	}
	for name, path in pairs(tanker_icons) do
		recipes["yeet-item-with-entity-data-" .. name] = {icons = {
			{icon = "__rubia-assets__/graphics/icons/yeet-base.png"},
			{icon = path, icon_size = 64, scale = 0.35, shift = {11.2, -11.2}},
			{icon = "__rubia-assets__/graphics/icons/yeet-base-foreground.png"},
		}}
		recipes["yeet-item-with-entity-data-bioluminescent-" .. name] = {icons = {
			{icon = "__rubia-assets__/graphics/icons/yeet-base.png"},
			{icon = "__tenebris-prime__/graphics/icons/item-glow.png", icon_size = 64, scale = 0.35, shift = {11.2, -11.2}},
			{icon = path, icon_size = 64, scale = 0.35, shift = {11.2, -11.2}},
			{icon = "__rubia-assets__/graphics/icons/yeet-base-foreground.png"},
		}}
		recipes["bioluminescent-" .. name .. "-recycling"] = {icons = {
			{icon = "__recycler__/graphics/icons/recycling.png"},
			{icon = "__tenebris-prime__/graphics/icons/item-glow.png", icon_size = 64, scale = 0.4},
			{icon = path, icon_size = 64, scale = 0.4},
			{icon = "__recycler__/graphics/icons/recycling-top.png"},
		}}
		recipes["bioluminescent-" .. name .. "-macerating"] = {icons = {
			{icon = "__Paracelsin-Graphics__/graphics/icons/macerating.png"},
			{icon = "__tenebris-prime__/graphics/icons/item-glow.png", icon_size = 64, scale = 0.4},
			{icon = path, icon_size = 64, scale = 0.4},
			{icon = "__Paracelsin-Graphics__/graphics/icons/macerating.png"},
		}}
	end
	local tanker_prototypes = {}
	for name, path in pairs(tanker_icons) do tanker_prototypes[name] = icon(path, 64) end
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
			["inhibitor-lamp-mk2"] = icon(lamp_icon, 64),
			["inhibitor-lamp-mk3"] = icon(lamp_icon, 64),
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
		capsule = {
			["ultravium-battery"] = icon(uv_battery_icon, 64),
			["ultravium-battery-pack"] = icon(uv_battery_icon, 64),
			["ultravium-power-cell"] = icon(uv_battery_icon, 64),
		},
		["item-with-entity-data"] = tanker_prototypes,
		["fluid-wagon"] = {
			gr_magnet_tanker = icon(tanker_icons.gr_magnet_tanker, 64),
			gr_magnet_tanker_pre = icon(tanker_icons.gr_magnet_tanker_pre, 64),
		},
		technology = {
			["uv-turret-mk2"] = icon("__base__/graphics/technology/laser-turret.png", 256),
			["inhibitor-lamp-mk2"] = icon("__terrapalus-updated__/graphics/technology/inhibitor-lamp.png", 256),
			["inhibitor-lamp-mk3"] = icon("__terrapalus-updated__/graphics/technology/inhibitor-lamp.png", 256),
			["void-disk-refining"] = icon(
				"__VoidProcessing-Updated__/graphics/technology/void-data-disk_256.png", 256),
		},
		["electric-turret"] = {
			["uv-spotlight"] = icon("__base__/graphics/icons/laser-turret.png"),
		},
		lamp = {
			["inhibitor-lamp"] = icon("__base__/graphics/icons/small-lamp.png"),
			["inhibitor-lamp-mk2"] = icon("__base__/graphics/icons/small-lamp.png"),
			["inhibitor-lamp-mk3"] = icon("__base__/graphics/icons/small-lamp.png"),
		},
		recipe = recipes,
	}})
	return recipes
end

local modules = require("prototypes.ui.distinct_icons.init")
world()
modules.data_updates()
modules.data_final_fixes_technologies()
modules.data_final_fixes()
local function has_layer(prototype, path, expected_shift)
	for _, layer in ipairs(prototype and prototype.icons or {}) do
		if layer.icon == path and (not expected_shift or equal(layer.shift, expected_shift)) then return true end
	end
	return false
end
local function find_layer(prototype, path)
	for _, layer in ipairs(prototype and prototype.icons or {}) do
		if layer.icon == path then return layer end
	end
	return nil
end
for _, entry in ipairs({{"inhibitor-lamp-mk2", 2}, {"inhibitor-lamp-mk3", 3}}) do
	local signal = "__base__/graphics/icons/signal/signal_" .. entry[2] .. ".png"
	for _, prototype_type in ipairs({"item", "lamp"}) do
		check(has_layer(data.raw[prototype_type][entry[1]], signal, {8, -8}),
			"data_updates to data_final_fixes puts the " .. entry[1] .. " " .. prototype_type .. " badge above-right")
	end
	check(has_layer(data.raw.technology[entry[1]], signal, {40, -40}),
		"data_updates to data_final_fixes puts the " .. entry[1] .. " technology badge above-right")
end
check(has_layer(data.raw.recipe["inhibitor-lamp-mk2-recycling"],
	"__base__/graphics/icons/signal/signal_2.png"),
	"the inhibitor lamp recycling icon follows the final source layers")

world()
local final_icons = require("prototypes.ui.distinct_icons.final_icons")
local queue_icons = require("prototypes.ui.distinct_icons.queue_icons.init")
local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, nested in pairs(value) do result[key] = copy(nested) end
	return result
end
rawset(table, "deepcopy", copy)

---@param records DistinctIconRecord[]
---@param prototype_type string
---@param name string
---@return DistinctIconRecord?
local function find_record(records, prototype_type, name)
	for _, record in ipairs(records) do
		if record.type == prototype_type and record.name == name then return record end
	end
	return nil
end

local productivity_record = find_record(final_icons.records, "technology", "linox-technology_adding-pipeline_samarium")
check(productivity_record and productivity_record.from and productivity_record.from.icons,
	"the final table has a technology with a productivity cube")
local productivity = {icons = copy(productivity_record.from.icons)}
data.raw.technology[productivity_record.name] = productivity
local productivity_source = copy(productivity.icons)
local productivity_expected = copy(productivity_record.to)
for _, layer in ipairs(productivity_expected) do
	if layer.icon == "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png"
		and layer.scale == 0.5 then
		layer.scale = 0.72
		layer.shift = {layer.shift[1] - 14.08, layer.shift[2] - 14.08}
	end
end
modules.data_final_fixes()
check(equal(productivity.icons, productivity_source),
	"data_final_fixes skips technologies until the technology pass")
modules.data_final_fixes_technologies()
check(equal(productivity.icons, productivity_expected),
	"data_final_fixes_technologies applies a final technology with an enlarged productivity cube")

local queue_technology_record = find_record(queue_icons, "technology", "igrys-glass-productivity")
check(queue_technology_record and queue_technology_record.from,
	"the queue table has the approved Igrys productivity technology")
local queue_technology = copy(queue_technology_record.from)
queue_technology.name = queue_technology_record.name
queue_technology.type = "technology"
queue_technology.max_level = "infinite"
queue_technology.unit = {count_formula = "1000*(L-1)", time = 60, ingredients = {{"automation-science-pack", 1}}}
queue_technology.effects = {}
data.raw.technology[queue_technology_record.name] = queue_technology
local queue_source = copy(queue_technology)
modules.data_final_fixes()
check(equal(queue_technology, queue_source), "data_final_fixes skips queue technologies")
local tech_pass_ok, tech_pass_error = pcall(modules.data_final_fixes_technologies)
check(tech_pass_ok, "a missing technology prototype is skipped without error: " .. tostring(tech_pass_error))
check(queue_technology.icon == nil and queue_technology.icon_size == nil
	and equal(queue_technology.icons, queue_technology_record.to),
	"data_final_fixes_technologies applies the queue technology before continuations are made")
local order_file = assert(io.open("data-final-fixes.lua", "r"), "Cannot read data-final-fixes.lua")
local order_source = order_file:read("*a")
order_file:close()
local executable_order_source = order_source:gsub("%-%-[^\n]*", "")
local icon_pass_position = executable_order_source:find(
	'require("prototypes.ui.distinct_icons.init").data_final_fixes_technologies()', 1, true)
local cards_pass_position = executable_order_source:find(
	'require("prototypes.balance.common.infinite_research_cards").data_final_fixes()', 1, true)
check(icon_pass_position and cards_pass_position and icon_pass_position < cards_pass_position,
	"data-final-fixes applies technology icons before creating infinite research continuations")

data.raw.tool = {['calidus-tech-card'] = {
	type = "tool", name = "calidus-tech-card", icon = "calidus-card.png", icon_size = 64, stack_size = 1,
}}
data.raw.recipe["calidus-tech-card"] = {
	type = "recipe", name = "calidus-tech-card", enabled = true,
	ingredients = {{type = "item", name = "automation-science-pack", amount = 1}},
}
data.raw.lab = {fixture = {
	name = "fixture", inputs = {"calidus-tech-card"}, energy_usage = "1W",
	energy_source = {type = "electric", usage_priority = "secondary-input"},
}}
rawset(_G, "settings", {startup = {['razi-infinite-research-cards'] = {value = true}}})
data.extend = function(_, prototypes)
	for _, prototype in ipairs(prototypes) do
		data.raw[prototype.type] = data.raw[prototype.type] or {}
		data.raw[prototype.type][prototype.name] = prototype
	end
end
require("prototypes.balance.common.infinite_research_cards").data_final_fixes()
local continuation = data.raw.technology["razi-cards-" .. queue_technology_record.name .. "-6"]
check(continuation and #continuation.icons == #queue_technology_record.to + 1,
	"infinite_research_cards creates the continuation for the queued technology")
local continuation_source_icons = copy(queue_technology.icons)
for index, layer in ipairs(queue_technology_record.to) do
	check(equal(continuation.icons[index], layer) and equal(continuation.icons[index], continuation_source_icons[index]),
		"the continuation uses the final technology icon layer " .. index)
end
local continuation_icons = copy(continuation.icons)
modules.data_final_fixes()
check(equal(continuation.icons, continuation_icons), "the non-technology pass leaves the continuation icon alone")

local mismatch = icon("__another-mod__/icons/unchanged.png", 64)
data.raw.item["test-distinct-icon-mismatch"] = mismatch
local original_mods, original_logs = mods, logs
logs = {}
final_icons.apply({{
	type = "item", name = "test-distinct-icon-mismatch", why = "test mismatch",
	from = {icon = "expected.png", icon_size = 64},
	to = {{icon = "replacement.png", icon_size = 64}},
}})
local mismatch_logged = false
for _, line in ipairs(logs) do
	if line == "razi-protocol: final icons skipped item test-distinct-icon-mismatch: icon changed" then
		mismatch_logged = true
	end
end
check(mismatch.icon == "__another-mod__/icons/unchanged.png" and mismatch.icons == nil and mismatch_logged,
	"a record with a mismatched from icon stays unchanged and is logged")
check(logs[2] == "razi-protocol: final icons applied 0, skipped 1",
	"a mismatched icon contributes to the skipped summary count")

local missing_mod_record = {
	type = "item", name = "test-missing-icon-mod", why = "test missing target mod",
	from = {icon = "__base__/graphics/icons/iron-plate.png", icon_size = 64},
	to = {{icon = "__missing-mod__/graphics/icons/iron-plate.png", icon_size = 64}},
}
local missing_mod_prototype = icon("__base__/graphics/icons/iron-plate.png", 64)
data.raw.item[missing_mod_record.name] = missing_mod_prototype
rawset(_G, "mods", {base = "test"})
logs = {}
final_icons.apply({missing_mod_record})
check(missing_mod_prototype.icon == "__base__/graphics/icons/iron-plate.png"
	and missing_mod_prototype.icons == nil,
	"a target icon from an unloaded mod leaves the prototype unchanged")
check(logs[1] == "razi-protocol: distinct icon skipped item test-missing-icon-mod: needs mod missing-mod",
	"a missing target mod is logged with its name")
check(logs[2] == "razi-protocol: final icons applied 0, skipped 1",
	"an unloaded target mod contributes to the skipped summary count")

rawset(_G, "mods", {base = "test", ["missing-mod"] = "1.0.0"})
logs = {}
final_icons.apply({missing_mod_record})
check(equal(missing_mod_prototype.icons, missing_mod_record.to) and missing_mod_prototype.icon == nil,
	"the same target icon applies when its mod is loaded")
check(logs[2] == "razi-protocol: final icons applied 1, skipped 0",
	"an applied icon contributes to the applied summary count")

rawset(_G, "mods", {base = "test", ["razi-protocol"] = "test"})
local technology_size_record = {
	type = "technology", name = "test-technology-icon-size", why = "test technology size",
	from = {icon = "technology-size.png", icon_size = 64},
	to = {{icon = "__razi-protocol__/graphics/icons/distinct/text-3-s6.png", icon_size = 64}},
}
local technology_size_prototype = {
	icons = {{icon = "technology-size.png", icon_size = 64, scale = 0.5}},
}
data.raw.technology[technology_size_record.name] = technology_size_prototype
logs = {}
final_icons.apply({technology_size_record})
check(technology_size_prototype.icons[1].icon == "technology-size.png"
	and logs[1] == "razi-protocol: final icons skipped technology test-technology-icon-size: icon changed",
	"technology sources use technology icon dimensions when matching default layers")

local core_and_razi_record = {
	type = "item", name = "test-core-and-razi-icons", why = "test core and razi layers",
	from = {icon = "__base__/graphics/icons/copper-plate.png", icon_size = 64},
	to = {
		{icon = "__core__/graphics/icons/signal/signal_1.png", icon_size = 64},
		{icon = "__razi-protocol__/graphics/icons/distinct/text-1-s6.png", icon_size = 64},
	},
}
local core_and_razi_prototype = icon("__base__/graphics/icons/copper-plate.png", 64)
data.raw.item[core_and_razi_record.name] = core_and_razi_prototype
rawset(_G, "mods", {base = "test", ["razi-protocol"] = "test"})
logs = {}
final_icons.apply({core_and_razi_record})
check(equal(core_and_razi_prototype.icons, core_and_razi_record.to),
	"core and razi-protocol icon layers apply with only base and razi loaded")

local alternative_record = {
	type = "item", name = "test-alternative-icon-mod", why = "test alternative source mod",
	from = {icon = "__base__/graphics/icons/steel-plate.png", icon_size = 64},
	to = {{icon = "__razi-protocol__/graphics/icons/distinct/text-2-s6.png", icon_size = 64}},
}
local alternative_prototype = icon("__base__/graphics/icons/steel-plate.png", 64)
data.raw.item[alternative_record.name] = alternative_prototype
logs = {}
final_icons.apply({alternative_record}, {
	["item/test-alternative-icon-mod"] = {
		icon = "__missing-alternative-mod__/graphics/icons/steel-plate.png", icon_size = 64,
	},
})
check(alternative_prototype.icon == "__base__/graphics/icons/steel-plate.png"
	and alternative_prototype.icons == nil,
	"an unloaded alternative source mod also leaves the prototype unchanged")
check(logs[1] == "razi-protocol: distinct icon skipped item test-alternative-icon-mod: needs mod missing-alternative-mod",
	"an unloaded alternative source mod is logged")

local alternative_layer_record = {
	type = "item", name = "test-alternative-layer-mod", why = "test alternative layer mod",
	from = {icon = "__base__/graphics/icons/steel-plate.png", icon_size = 64},
	to = {{icon = "__razi-protocol__/graphics/icons/distinct/text-4-s6.png", icon_size = 64}},
}
local alternative_layer_prototype = icon("__base__/graphics/icons/steel-plate.png", 64)
data.raw.item[alternative_layer_record.name] = alternative_layer_prototype
logs = {}
final_icons.apply({alternative_layer_record}, {
	["item/test-alternative-layer-mod"] = {
		icon = "__base__/graphics/icons/steel-plate.png", icon_size = 64,
		icons = {{icon = "__missing-alternative-layer-mod__/graphics/icons/steel-plate.png", icon_size = 64}},
	},
})
check(alternative_layer_prototype.icon == "__base__/graphics/icons/steel-plate.png"
	and logs[1] == "razi-protocol: distinct icon skipped item test-alternative-layer-mod: needs mod missing-alternative-layer-mod",
	"an unloaded layer from an alternative source leaves the prototype unchanged")

local fallback_record = {
	type = "item", name = "test-alternative-source-fallback", why = "test alternative source fallback",
	from = {icon = "__base__/graphics/icons/iron-plate.png", icon_size = 64},
	to = {{icon = "__razi-protocol__/graphics/icons/distinct/text-5-s6.png", icon_size = 64}},
}
local fallback_prototype = icon("__base__/graphics/icons/steel-plate.png", 64)
data.raw.item[fallback_record.name] = fallback_prototype
logs = {}
final_icons.apply({fallback_record}, {
	["item/test-alternative-source-fallback"] = {
		icon = "__base__/graphics/icons/steel-plate.png", icon_size = 64,
	},
})
check(equal(fallback_prototype.icons, fallback_record.to) and fallback_prototype.icon == nil,
	"a matching alternative source icon can apply the approved layers")
check(logs[2] == "razi-protocol: final icons applied 1, skipped 0",
	"a fallback source contributes to the applied summary count")
rawset(_G, "mods", original_mods)
logs = original_logs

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
modules.data_final_fixes_technologies()
modules.data_final_fixes()
for _, record in ipairs(final_icons.records) do
	local prototypes = data.raw[record.type]
	local prototype = prototypes and prototypes[record.name]
	if prototype then
		local expected = record.to
		if record.type == "technology" and record.to then
			expected = copy(record.to)
			for _, layer in ipairs(expected) do
				if layer.icon == "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png"
					and layer.scale == 0.5 then
					local shift = layer.shift or {0, 0}
					layer.scale = 0.72
					layer.shift = {(shift[1] or shift.x or 0) - 14.08, (shift[2] or shift.y or 0) - 14.08}
				end
			end
		end
		check(prototype.icon == nil and prototype.icon_size == nil and equal(prototype.icons, expected),
			"table-owned " .. record.type .. " " .. record.name .. " receives final icons")
	end
end

for _, entry in ipairs({{"ultravium-battery-pack", 2}, {"ultravium-power-cell", 3}}) do
	local prototype = data.raw.capsule[entry[1]]
	local signal = "__base__/graphics/icons/signal/signal_" .. entry[2] .. ".png"
	check(prototype.icons[1].icon == "__terrapalus-updated__/graphics/icons/uv-battery.png"
		and has_layer(prototype, signal, {8, -8}), entry[1] .. " capsule receives its tier badge")
	local recipe = data.raw.recipe[entry[1]]
	check(has_layer(recipe, signal, {8, -8}), entry[1] .. " recipe receives its tier badge")
	local mirror = data.raw.recipe["usnr_aperture_control_" .. entry[1]]
	local mirror_battery = find_layer(mirror, "__terrapalus-updated__/graphics/icons/uv-battery.png")
	local mirror_badge = find_layer(mirror, signal)
	check(mirror.icons[1].icon == "__ultimateCore-5__/graphics/usnr/usnr_helion_core/usnr_helion_core_icon.png"
		and mirror_battery and mirror_badge and mirror_battery.draw_background == false
		and math.abs(mirror_badge.scale - 0.175) < 1e-9
		and math.abs(mirror_badge.shift[1] - 13.6) < 1e-9 and math.abs(mirror_badge.shift[2] - 2.4) < 1e-9,
		entry[1] .. " USNR mirror replaces its product layer and keeps the core")
end
check(data.raw.capsule["ultravium-battery"].icon == "__terrapalus-updated__/graphics/icons/uv-battery.png"
	and data.raw.capsule["ultravium-battery"].icons == nil, "the original Ultravium battery stays unchanged")

local tanker_sources = {
	gr_magnet_tanker = "__248k-Redux-train-graphics__/ressources/gr_magnet_train/gr_magnet_train_wagon_item.png",
	gr_magnet_tanker_pre = "__248k-Redux-train-graphics__/ressources/gr_magnet_train/gr_magnet_train_wagon_pre_item.png",
}
for name, path in pairs(tanker_sources) do
	for _, recipe_name in ipairs({
		"yeet-item-with-entity-data-" .. name,
		"yeet-item-with-entity-data-bioluminescent-" .. name,
		"bioluminescent-" .. name .. "-recycling",
		"bioluminescent-" .. name .. "-macerating",
	}) do
		local recipe = data.raw.recipe[recipe_name]
		local source = find_layer(recipe, path)
		check(source and equal(source.tint, {0.5, 0.68, 1, 1}), recipe_name .. " receives the tanker tint")
		if recipe_name:find("bioluminescent", 1, true) then
			check(has_layer(recipe, "__tenebris-prime__/graphics/icons/item-glow.png"),
				recipe_name .. " keeps its E.A.R.S. glow layer")
		end
		local changed_log = false
		for _, line in ipairs(logs) do
			if line == "razi-protocol: derived icon recipe " .. recipe_name .. " changed" then changed_log = true end
		end
		check(changed_log, recipe_name .. " has an individual change log")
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

for _, with_shchierbin in ipairs({false, true}) do
	world(false, with_shchierbin)
	modules.data_final_fixes()
	local sulfur_recipe = data.raw.recipe["sulfur-reduction"]
	check(sulfur_recipe.icons and sulfur_recipe.icons[2].icon == "__corrundum__/graphics/icons/fluid/sulfur-dioxide.png",
		"sulfur-reduction uses Corrundum's sulfur dioxide icon with Shchierbin=" .. tostring(with_shchierbin))
end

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
modules.data_final_fixes_technologies()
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

local sulfur_icon = "__corrundum__/graphics/icons/fluid/sulfur-dioxide.png"
local sulfur_recipe = icon("__base__/graphics/icons/fluid/water.png", 64)
rawset(_G, "mods", {base = "test", corrundum = "1.0.51"})
rawset(_G, "data", {raw = {recipe = { ["sulfur-reduction"] = sulfur_recipe }}})
modules.data_final_fixes()
check(sulfur_recipe.icon == nil and sulfur_recipe.icons and sulfur_recipe.icons[2]
	and sulfur_recipe.icons[2].icon == sulfur_icon,
	"sulfur-reduction uses Corrundum artwork when Shchierbin is absent")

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
local placement_record = {
	type = "item", name = "test-derived-placement", why = "test",
	from = {icons = {
		{icon = "same-base.png", icon_size = 64},
		{icon = "same-tier.png", icon_size = 64, scale = 0.25, shift = {8, 8}},
	}},
	to = {
		{icon = "same-base.png", icon_size = 64},
		{icon = "same-tier.png", icon_size = 64, scale = 0.25, shift = {8, -8}},
	},
}
derived_table.records[#derived_table.records + 1] = placement_record
local composite = {icons = {
	{icon = "frame.png", icon_size = 64},
	{icon = "old-composite-base.png", icon_size = 64, scale = 0.4},
	{icon = "old-composite-mark.png", icon_size = 64, scale = 0.08, shift = {3.2, 3.2}},
	{icon = "process.png", icon_size = 64},
}}
local already_copy = {icons = {
	{icon = "frame.png", icon_size = 64},
	{icon = "new-source.png", icon_size = 64, scale = 0.4, shift = {2, -2}},
	{icon = "new-mark.png", icon_size = 64, scale = 0.16, shift = {5.2, -5.2}},
	{icon = "process.png", icon_size = 64},
}}
local placement = {icons = {
	{icon = "frame.png", icon_size = 64},
	{icon = "same-base.png", icon_size = 64, scale = 0.4, shift = {2, -2}},
	{icon = "same-tier.png", icon_size = 64, scale = 0.2, shift = {8.4, 4.4}},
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
		["test-derived-placement"] = {icons = copy(placement_record.to)},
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
		["test-derived-placement-recycling"] = placement,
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
check(#placement.icons == 4 and placement.icons[3].icon == "same-tier.png"
	and math.abs(placement.icons[3].shift[1] - 8.4) < 1e-9
	and math.abs(placement.icons[3].shift[2] + 8.4) < 1e-9,
	"a derived badge with the same image but the wrong shift is rebuilt")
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
check(logs[#logs]:match("^razi%-protocol: derived icons rebuilt %d+, already %d+, skipped %d+"),
	"derived icon changes have a per-prototype log and a summary")

local placement_change_count = 0
for _, line in ipairs(logs) do
	if line == "razi-protocol: derived icon recipe test-derived-placement-recycling changed" then
		placement_change_count = placement_change_count + 1
	end
end
require("prototypes.ui.distinct_icons.derived").data_final_fixes()
local placement_change_count_after_repeat = 0
for _, line in ipairs(logs) do
	if line == "razi-protocol: derived icon recipe test-derived-placement-recycling changed" then
		placement_change_count_after_repeat = placement_change_count_after_repeat + 1
	end
end
check(placement_change_count == 1 and placement_change_count_after_repeat == 1
	and math.abs(placement.icons[3].shift[2] + 8.4) < 1e-9,
	"a second derived pass leaves the corrected badge placement alone")

-- Reload init with dummy queue records and an older module rule for the same item.
local init_module_name = "prototypes.ui.distinct_icons.init"
local queue_module_name = "prototypes.ui.distinct_icons.queue_icons.init"
local terrapalus_module_name = "prototypes.ui.distinct_icons.terrapalus"
local previous_init = package.loaded[init_module_name]
local previous_queue = package.loaded[queue_module_name]
local previous_terrapalus = package.loaded[terrapalus_module_name]
local dummy_queue_records = {
	{type = "item", name = "test-queue-item", why = "test", from = {icon = "queue-item-old.png", icon_size = 64},
		to = {{icon = "queue-item-new.png", icon_size = 64}}},
	{type = "recipe", name = "test-queue-recipe", why = "test", from = {icon = "queue-recipe-old.png", icon_size = 64},
		to = {{icon = "queue-recipe-new.png", icon_size = 64}}},
	{type = "item", name = "test-queue-missing-mod", why = "test", from = {icon = "queue-missing-old.png", icon_size = 64},
		to = {{icon = "__queue-missing-mod__/graphics/icons/item.png", icon_size = 64}}},
}
local legacy_queue_rule = {
	type = "item", name = "test-queue-item", mod = "test-legacy",
	source = {icon = "queue-item-old.png"},
	icons = function() return {{icon = "legacy-rule.png", icon_size = 64}} end,
}
local legacy_queue_module
legacy_queue_module = {
	rules = {legacy_queue_rule},
	data_updates = function() icon_rules.apply(legacy_queue_module.rules) end,
}
package.loaded[queue_module_name] = dummy_queue_records
package.loaded[terrapalus_module_name] = legacy_queue_module
package.loaded[init_module_name] = nil
local queue_test_modules = require(init_module_name)
rawset(_G, "mods", { ["test-legacy"] = "1.0.0" })
rawset(_G, "data", {raw = {
	item = {
		["test-queue-item"] = icon("queue-item-old.png", 64),
		["test-queue-missing-mod"] = icon("queue-missing-old.png", 64),
	},
	recipe = { ["test-queue-recipe"] = icon("queue-recipe-old.png", 64) },
}})
check(#legacy_queue_module.rules == 0, "queue-owned prototypes discard older module icon rules")
queue_test_modules.data_updates()
queue_test_modules.data_final_fixes_technologies()
check(data.raw.item["test-queue-item"].icon == "queue-item-old.png"
	and data.raw.recipe["test-queue-recipe"].icon == "queue-recipe-old.png",
	"the technology-only pass leaves queue item and recipe records untouched")
queue_test_modules.data_final_fixes()
check(equal(data.raw.item["test-queue-item"].icons, dummy_queue_records[1].to)
	and equal(data.raw.recipe["test-queue-recipe"].icons, dummy_queue_records[2].to),
	"data_final_fixes applies queue item and recipe records")
check(data.raw.item["test-queue-missing-mod"].icon == "queue-missing-old.png"
	and data.raw.item["test-queue-missing-mod"].icons == nil,
	"queue records that need an unloaded mod leave their prototype unchanged")
local queue_missing_mod_logged = false
for _, line in ipairs(logs) do
	if line == "razi-protocol: distinct icon skipped item test-queue-missing-mod: needs mod queue-missing-mod" then
		queue_missing_mod_logged = true
	end
end
check(queue_missing_mod_logged, "queue records log the missing target mod")
package.loaded[init_module_name] = previous_init
package.loaded[queue_module_name] = previous_queue
package.loaded[terrapalus_module_name] = previous_terrapalus

local entity_looks = require("prototypes.ui.distinct_icons.entity_looks")
local entity_look_cases = {
	{
		type = "storage-tank",
		name = "usnr_duct_cross",
		directions = {
			north = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross-shadow.png"},
			east = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross-shadow.png"},
			south = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross-shadow.png"},
			west = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross-shadow.png"},
		},
	},
	{
		type = "storage-tank",
		name = "usnr_duct_curve",
		directions = {
			north = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-up-left.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-up-left-shadow.png"},
			east = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-up-right.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-up-right-shadow.png"},
			south = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-down-right.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-down-right-shadow.png"},
			west = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-down-left.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-down-left-shadow.png"},
		},
	},
	{
		type = "storage-tank",
		name = "usnr_duct_small",
		directions = {
			north = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-vertical.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-vertical-shadow.png"},
			east = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-horizontal.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-horizontal-shadow.png"},
			south = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-vertical.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-vertical-shadow.png"},
			west = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-horizontal.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-horizontal-shadow.png"},
		},
	},
	{
		type = "storage-tank",
		name = "usnr_duct_t_junction",
		directions = {
			north = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-up.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-up-shadow.png"},
			east = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-right.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-right-shadow.png"},
			south = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-down.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-down-shadow.png"},
			west = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-left.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-left-shadow.png"},
		},
	},
	{
		type = "pipe-to-ground",
		name = "usnr_duct_underground",
		directions = {
			north = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-up.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-up-shadow.png"},
			east = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-right.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-right-shadow.png"},
			south = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-down.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-down-shadow.png"},
			west = {"__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-left.png",
				"__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-left-shadow.png"},
		},
	},
}

---@param files string[]
---@return table
local function test_directional_sprite(files)
	return {layers = {{filename = files[1]}, {filename = files[2], draw_as_shadow = true}}}
end

---@param directions table<string, string[]>
---@return table<string, table>
local function test_directional_pictures(directions)
	local pictures = {}
	for direction, files in pairs(directions) do
		pictures[direction] = test_directional_sprite(files)
	end
	return pictures
end

rawset(_G, "mods", {
	usnr = "test",
	["exotic-space-industries-razi"] = "test",
	["moon-eneas"] = "test",
})
local entity_raw = {item = {}, ["storage-tank"] = {}, ["pipe-to-ground"] = {}, beacon = {}}
rawset(_G, "data", {raw = entity_raw})
for _, target in ipairs(entity_look_cases) do
	local directional = test_directional_pictures(target.directions)
	local pictures = target.type == "storage-tank" and {picture = directional} or directional
	entity_raw[target.type][target.name] = {type = target.type, name = target.name, pictures = pictures}
end
local warp_animation = {
	filename = "__exotic-space-industries-graphics-1__/graphics/entities/alien-beacon_animation.png",
	frame_count = 16,
}
entity_raw.beacon["ei-warp-beacon"] = {
	type = "beacon", name = "ei-warp-beacon", animation = warp_animation,
}
local expected_artifact_pictures = {
	{filename = "__assets-eneas__/graphics/icons/artifact-1.png"},
	{filename = "__assets-eneas__/graphics/icons/artifact-2.png"},
	{filename = "__assets-eneas__/graphics/icons/artifact-3.png"},
	{filename = "__assets-eneas__/graphics/icons/artifact-4.png"},
	{filename = "__assets-eneas__/graphics/icons/artifact-5.png"},
	{filename = "__assets-eneas__/graphics/icons/artifact-6.png"},
}
entity_raw.item["eneas-artifact"] = {
	type = "item", name = "eneas-artifact", icons = {{icon = "__assets-eneas__/graphics/icons/artifact-clean.png"}},
	pictures = expected_artifact_pictures,
}
logs = {}
entity_looks.data_final_fixes()
for _, target in ipairs(entity_look_cases) do
	local prototype = entity_raw[target.type][target.name]
	local directional = target.type == "storage-tank" and prototype.pictures.picture or prototype.pictures
	for direction in pairs(target.directions) do
		local layers = directional[direction].layers
		check(equal(layers[1].tint, {0.62, 0.78, 1.0}),
			"USNR " .. target.name .. " tints the expected " .. direction .. " layer")
		check(layers[2].tint == nil, "USNR " .. target.name .. " leaves the " .. direction .. " shadow unchanged")
	end
end
check(equal(warp_animation.tint, {0.5, 0.85, 1.0}), "the warp beacon animation receives the blue tint")
check(entity_raw.item["eneas-artifact"].pictures == nil,
	"matching artifact pictures are removed after the clean icon is applied")
check(#logs == 22, "every changed entity layer and artifact picture list is logged")

local cross = entity_raw["storage-tank"]["usnr_duct_cross"]
local cross_north_layer = cross.pictures.picture.north.layers[1]
cross_north_layer.tint = nil
cross_north_layer.draw_as_shadow = true
logs = {}
entity_looks.data_final_fixes()
check(cross_north_layer.tint == nil, "a matching layer marked as a shadow stays untinted")
local shadow_skip_logged = false
for _, line in ipairs(logs) do
	if line:find("usnr_duct_cross at pictures%.picture%.north%.layers%.1: layer is marked as a shadow") then
		shadow_skip_logged = true
	end
end
check(shadow_skip_logged, "a layer marked as a shadow is logged")
cross_north_layer.draw_as_shadow = nil
entity_looks.data_final_fixes()

for _, direction in pairs({"north", "east", "south", "west"}) do
	cross.pictures.picture[direction].layers[1].filename = "unexpected-cross-layer.png"
	cross.pictures.picture[direction].layers[1].tint = nil
end
local missing_cross = cross
entity_raw["storage-tank"]["usnr_duct_cross"] = nil
logs = {}
entity_looks.data_final_fixes()
check(entity_raw["storage-tank"]["usnr_duct_cross"] == nil,
	"a missing USNR prototype does not stop the entity pass")
local cross_skip_logged = false
for _, line in ipairs(logs) do
	if line:find("storage%-tank usnr_duct_cross: prototype is missing") then cross_skip_logged = true end
end
check(cross_skip_logged, "a missing USNR prototype is logged")
entity_raw["storage-tank"]["usnr_duct_cross"] = missing_cross
logs = {}
entity_looks.data_final_fixes()
local cross_filename_skips = 0
for _, line in ipairs(logs) do
	if line:find("storage%-tank usnr_duct_cross at pictures%.picture%.") and line:find("expected filename") then
		cross_filename_skips = cross_filename_skips + 1
	end
end
check(cross_filename_skips == 4, "every USNR direction with a different filename is logged and skipped")
for _, direction in pairs({"north", "east", "south", "west"}) do
	check(cross.pictures.picture[direction].layers[1].tint == nil,
		"an unexpected USNR " .. direction .. " layer stays untinted")
end

entity_raw.item["eneas-artifact"].pictures = copy(expected_artifact_pictures)
entity_raw.item["eneas-artifact"].pictures[6].filename = "__assets-eneas__/graphics/icons/unexpected.png"
logs = {}
entity_looks.data_final_fixes()
check(entity_raw.item["eneas-artifact"].pictures[6].filename == "__assets-eneas__/graphics/icons/unexpected.png",
	"artifact pictures stay when one filename differs")
local artifact_skip_logged = false
for _, line in ipairs(logs) do
	if line:find("pictures do not match the six expected files") then artifact_skip_logged = true end
end
check(artifact_skip_logged, "a mismatched artifact picture list is logged")

entity_raw.item["eneas-artifact"].pictures = copy(expected_artifact_pictures)
entity_raw.item["eneas-artifact"].icon = "__assets-eneas__/graphics/icons/artifact-1.png"
logs = {}
entity_looks.data_final_fixes()
check(entity_raw.item["eneas-artifact"].pictures ~= nil,
	"artifact pictures stay when the active icon does not match artifact-clean.png")
local artifact_icon_skip_logged = false
for _, line in ipairs(logs) do
	if line:find("eneas%-artifact: icon does not match artifact%-clean%.png") then artifact_icon_skip_logged = true end
end
check(artifact_icon_skip_logged, "an unexpected artifact icon is logged")

print("ok")
