package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
rawset(_G, "mods", {base = "1.0"})

local apply_module = require("prototypes.ui.distinct_icons.final_icons_apply")

local records = {}
local to = {{icon = "entity-replacement.png", icon_size = 64}}
apply_module.add_item_and_entity(records, "fixture-entity-item", "assembling-machine",
	"__base__/graphics/icons/assembling-machine-1.png", to, "fixture default item size")
check(#records == 2, "an item-and-entity rule creates both records")
check(records[1].type == "item" and records[2].type == "assembling-machine",
	"the helper records the item and entity types")
check(records[1].from.icon_size == 64 and records[2].from.icon_size == 64,
	"an omitted item size defaults to 64 for both records")
check(records[1].from == records[2].from and records[1].to == records[2].to,
	"the item and entity records share the declared source and target layers")

local apply = apply_module.apply
local applied_layers = {{icon = "replacement.png", icon_size = 64}}
local incomplete_icon = {icon = "old-icon.png", icon_size = 64}
local incomplete_icons = {icons = {{icon = "old-icons.png", icon_size = 64}}}
local empty_icon = {}
rawset(_G, "data", {raw = {item = {
	["fixture-incomplete-icon"] = incomplete_icon,
	["fixture-incomplete-icons"] = incomplete_icons,
	["fixture-empty-icon"] = empty_icon,
}}})

local function record(name)
	return {type = "item", name = name, why = "fixture", to = applied_layers}
end

logs = {}
apply({record("fixture-incomplete-icon"), record("fixture-incomplete-icons")})
check(incomplete_icon.icon == "old-icon.png" and incomplete_icon.icons == nil,
	"a prototype with only icon set does not match a source-less record")
check(incomplete_icons.icon == nil and incomplete_icons.icons[1].icon == "old-icons.png",
	"a prototype with only icons set does not match a source-less record")
check(logs[1] == "razi-protocol: final icons skipped item fixture-incomplete-icon: icon changed"
	and logs[2] == "razi-protocol: final icons skipped item fixture-incomplete-icons: icon changed",
	"partially iconed prototypes are logged as mismatches")

logs = {}
apply({record("fixture-empty-icon")})
check(empty_icon.icon == nil and empty_icon.icon_size == nil
	and empty_icon.icons[1].icon == "replacement.png" and empty_icon.icons[1] ~= applied_layers[1],
	"a prototype with neither icon nor icons matches a source-less record")

local missing_target = {
	type = "item", name = "fixture-missing-icon-mod", why = "fixture",
	from = {icon = "__base__/graphics/icons/iron-plate.png", icon_size = 64},
	to = {{icon = "__fixture-missing__/graphics/icons/iron-plate.png", icon_size = 64}},
}
local missing_prototype = {icon = "__base__/graphics/icons/iron-plate.png", icon_size = 64}
data.raw.item[missing_target.name] = missing_prototype
logs = {}
apply({missing_target})
check(missing_prototype.icon == "__base__/graphics/icons/iron-plate.png" and missing_prototype.icons == nil,
	"a missing target mod leaves a matching source unchanged")
check(logs[1] == "razi-protocol: distinct icon skipped item fixture-missing-icon-mod: needs mod fixture-missing",
	"a missing target mod takes the skip path")

print("ok: final icon apply records, source-less matches, and missing mods")
