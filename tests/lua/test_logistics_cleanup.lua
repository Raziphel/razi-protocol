---@diagnostic disable: missing-fields
-- Railgun turrets keep the combat subgroup assigned by their source mod.
local raw = {
	["item-group"] = { ["razi-infrastructure"] = {} },
	["item-subgroup"] = { turret = { group = "combat" } },
	item = { ["railgun-turret"] = { subgroup = "turret" } },
	recipe = {
		["railgun-turret"] = { subgroup = "turret", result = "railgun-turret" }
	}
}
rawset(_G, "data", {
	raw = raw,
	extend = function(_, prototypes)
		for _, prototype in ipairs(prototypes) do
			raw[prototype.type] = raw[prototype.type] or {}
			raw[prototype.type][prototype.name] = prototype
		end
	end
})

require("prototypes.ui.logistics_cleanup").data_final_fixes()

local function check(value, message)
	if not value then error(message, 2) end
end

check(raw.item["railgun-turret"].subgroup == "turret",
	"Railgun turret item left the source turret subgroup")
check(raw.recipe["railgun-turret"].subgroup == "turret",
	"Railgun turret recipe left the source turret subgroup")
check(raw["item-subgroup"]["razi-infrastructure-misc"] == nil,
	"Unused infrastructure misc subgroup was created")

-- Name patterns move an item with its recipe, and a recipe whose own name or first result matches. A name that
-- matches the rail and the power patterns ends in power.
raw = {
	item = {
		["fast-rail"] = {},
		["big-electric-pole"] = {},
		["railgun-ammo"] = {subgroup = "ammo"},
	},
	["rail-planner"] = {["rail-ramp"] = {}},
	recipe = {
		["fast-rail"] = {subgroup = "x"},
		["make-pole"] = {subgroup = "x", results = {{type = "item", name = "big-electric-pole", amount = 1}}},
		["make-stop"] = {subgroup = "x", results = {{"train-stop-2", 1}}},
		["rail-electric-pole"] = {subgroup = "x"},
		["railgun-ammo"] = {subgroup = "ammo", results = {{type = "item", name = "railgun-ammo", amount = 1}}},
		["no-results"] = {subgroup = "x"},
	},
}
data.raw = raw
require("prototypes.ui.logistics_cleanup").data_final_fixes()
check(raw.item["fast-rail"].subgroup == "razi-infrastructure-rail", "a rail item was not moved")
check(raw.recipe["fast-rail"].subgroup == "razi-infrastructure-rail", "a rail recipe was not moved")
check(raw["rail-planner"]["rail-ramp"].subgroup == "razi-infrastructure-rail", "a rail planner was not moved")
check(raw.item["big-electric-pole"].subgroup == "razi-infrastructure-power", "a pole item was not moved")
check(raw.recipe["make-pole"].subgroup == "razi-infrastructure-power", "a recipe by its result was not moved")
check(raw.recipe["make-stop"].subgroup == "razi-infrastructure-rail", "a recipe by its short result was not moved")
check(raw.recipe["rail-electric-pole"].subgroup == "razi-infrastructure-power", "the later pattern list did not win")
check(raw.item["railgun-ammo"].subgroup == "ammo" and raw.recipe["railgun-ammo"].subgroup == "ammo",
	"railgun ammo was moved")
check(raw.recipe["no-results"].subgroup == "x", "an unmatched recipe was moved")

print("test_logistics_cleanup: ok")
