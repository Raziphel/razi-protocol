---@diagnostic disable: need-check-nil, undefined-field
---@diagnostic disable: inject-field, assign-type-mismatch
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then
		error(message, 2)
	end
end

if not table.deepcopy then
	local function deepcopy(value)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, entry in pairs(value) do
			copy[key] = deepcopy(entry)
		end
		return copy
	end
	table.deepcopy = deepcopy -- luacheck: ignore 122
end

local function same_value(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not same_value(value, right[key]) then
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

rawset(_G, "data", {raw = {
	item = {
		named = {name = "named", localised_name = {"item-name.named", {"?", "Nested"}}},
		placed = {name = "placed", place_result = "plain-entity"},
		copy = {name = "copy", place_result = "bio-entity"},
		missing = {name = "missing", place_result = "not-present"},
		unplaced = {name = "unplaced"},
		placed_equipment = {name = "placed-equipment", place_as_equipment_result = "battery"},
		copy_equipment = {name = "copy-equipment", place_as_equipment_result = "named-equipment"},
	},
	["assembling-machine"] = {
		["plain-entity"] = {name = "plain-entity"},
	},
	locomotive = {
		["bio-entity"] = {name = "bio-entity", localised_name = {"entity-name.bioluminescent-entity", {"entity-name.bio-entity"}}},
	},
	["battery-equipment"] = {
		battery = {name = "battery"},
	},
	["roboport-equipment"] = {
		["named-equipment"] = {name = "named-equipment", localised_name = {"equipment-name.named-equipment", {"Nested"}}},
	},
	fluid = {
		water = {name = "water"},
		named_fluid = {name = "named_fluid", localised_name = {"fluid-name.custom", {"Nested"}}},
	},
}})
rawset(_G, "defines", {prototypes = {
	item = {item = true},
	entity = { ["assembling-machine"] = true, locomotive = true },
	equipment = { ["battery-equipment"] = true, ["roboport-equipment"] = true },
}})

local display_names = require("prototypes.fixes.common.display_names")

local item_name = data.raw.item.named.localised_name
local copied_item_name = display_names.item(data.raw.item.named)
check(same_value(copied_item_name, item_name), "An item's own localised name should be returned")
check(copied_item_name ~= item_name and copied_item_name[2] ~= item_name[2], "An item's localised name should be deeply copied")
copied_item_name[2][2] = "Changed"
check(item_name[2][2] == "Nested", "Changing a returned item name should not change the prototype")

check(same_value(display_names.item(data.raw.item.placed), {"?", {"item-name.placed"}, {"entity-name.plain-entity"}, "placed"}),
	"A placed item should use its entity-name key when the entity has no localised name")

local entity_name = data.raw.locomotive["bio-entity"].localised_name
local copied_entity_name = display_names.item(data.raw.item.copy)
check(same_value(copied_entity_name,
	{"?", {"item-name.copy"}, {"entity-name.bioluminescent-entity", {"entity-name.bio-entity"}}, "copy"}),
	"A placed item should use the entity's localised name")
check(copied_entity_name[3] ~= entity_name and copied_entity_name[3][2] ~= entity_name[2], "The entity's localised name should be deeply copied")

copied_entity_name[3][2][1] = "Changed"
check(entity_name[2][1] == "entity-name.bio-entity", "Changing a returned entity name should not change the prototype")

check(same_value(display_names.item(data.raw.item.placed_equipment),
	{"?", {"item-name.placed-equipment"}, {"equipment-name.battery"}, "placed-equipment"}),
	"An equipment item should use its equipment-name key")
local equipment_name = data.raw["roboport-equipment"]["named-equipment"].localised_name
local copied_equipment_name = display_names.item(data.raw.item.copy_equipment)
check(same_value(copied_equipment_name,
	{"?", {"item-name.copy-equipment"}, {"equipment-name.named-equipment", {"Nested"}}, "copy-equipment"}),
	"An equipment item should use its localised name")
check(copied_equipment_name[3] ~= equipment_name and copied_equipment_name[3][2] ~= equipment_name[2],
	"Equipment localised names should be deeply copied")

check(same_value(display_names.item(data.raw.item.missing), {"?", {"item-name.missing"}, "missing"}),
	"A missing place-result prototype should use the item fallback")
check(same_value(display_names.item(data.raw.item.unplaced), {"?", {"item-name.unplaced"}, "unplaced"}),
	"An item without a place result should use the item fallback")
check(same_value(display_names.fluid(data.raw.fluid.water), {"fluid-name.water"}), "A fluid without a custom name should use its fluid-name key")

local fluid_name = data.raw.fluid.named_fluid.localised_name
local copied_fluid_name = display_names.fluid(data.raw.fluid.named_fluid)
check(same_value(copied_fluid_name, fluid_name), "A fluid's own localised name should be returned")
check(copied_fluid_name ~= fluid_name and copied_fluid_name[2] ~= fluid_name[2], "A fluid's localised name should be deeply copied")

print("test_display_names: ok")
