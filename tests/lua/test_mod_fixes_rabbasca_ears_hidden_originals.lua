package.path = "./?.lua;./?/init.lua;" .. package.path

---@param ok boolean
---@param message string
local function check(ok, message)
	if not ok then error(message, 2) end
end

local hidden_base = {name = "flare-stack", hidden = true}
local copy = {name = "harene-infused-flare-stack", factoriopedia_alternative = "flare-stack", next_upgrade = "next"}
local raw = {
	["assembling-machine"] = { [hidden_base.name] = hidden_base, [copy.name] = copy },
	["item-with-entity-data"] = {
		["flare-stack"] = {type = "item-with-entity-data", name = "flare-stack", hidden = true},
		["harene-infused-flare-stack"] = {type = "item-with-entity-data", name = "harene-infused-flare-stack"},
	},
	["item-subgroup"] = { ["flare-stack"] = {name = "flare-stack", hidden = false} },
	recipe = {
		["flare-stack"] = {name = "flare-stack", hidden = true},
		["harene-infused-flare-stack"] = {name = "harene-infused-flare-stack"},
		["planetaris-assembling-machine-4"] = {hidden = true},
	},
	technology = {test = {effects = {
		{type = "unlock-recipe", recipe = "harene-infused-flare-stack"},
		{type = "unlock-recipe", recipe = "unrelated-recipe"},
	}}},
}
local logs = {}
rawset(_G, "data", {raw = raw})
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
rawset(_G, "defines", {prototypes = {
	item = {item = true, ["item-with-entity-data"] = true},
	entity = { ["assembling-machine"] = true },
}})
package.loaded["prototypes.fixes.planet-rabbasca.ears_hidden_originals"] = nil
require("prototypes.fixes.planet-rabbasca.ears_hidden_originals").data_final_fixes()
check(raw["item-with-entity-data"]["harene-infused-flare-stack"].hidden == true, "the copied item is hidden")
check(raw.recipe["harene-infused-flare-stack"].hidden == true, "the copied recipe is hidden")
check(copy.hidden == true and copy.next_upgrade == nil, "the copied entity is hidden and loses its upgrade")
check(#raw.technology.test.effects == 1 and raw.technology.test.effects[1].recipe == "unrelated-recipe",
	"only technology unlocks of the hidden copy are removed")
check(#logs == 5, "every change is logged")
check(raw["item-subgroup"]["flare-stack"].hidden == false, "an item subgroup with an original's name is unchanged")

---@param missing string
local function check_partial(missing)
	local entity = {name = "flare-stack", hidden = missing ~= "entity"}
	local entity_copy = {name = "harene-infused-flare-stack", factoriopedia_alternative = "flare-stack", next_upgrade = "next"}
	local item = {name = "flare-stack", hidden = missing ~= "item"}
	local item_copy = {name = "harene-infused-flare-stack"}
	local recipe = {name = "flare-stack", hidden = missing ~= "recipe"}
	local recipe_copy = {name = "harene-infused-flare-stack"}
	local effects = {{type = "unlock-recipe", recipe = "harene-infused-flare-stack"}}
	rawset(_G, "data", {raw = {
		["assembling-machine"] = { [entity.name] = entity, [entity_copy.name] = entity_copy },
		item = { [item.name] = item, [item_copy.name] = item_copy },
		recipe = { [recipe.name] = recipe, [recipe_copy.name] = recipe_copy },
		technology = {test = {effects = effects}},
	}})
	package.loaded["prototypes.fixes.planet-rabbasca.ears_hidden_originals"] = nil
	require("prototypes.fixes.planet-rabbasca.ears_hidden_originals").data_final_fixes()
	check(entity_copy.hidden == nil and item_copy.hidden == nil and recipe_copy.hidden == nil,
		"copies remain visible when the original " .. missing .. " is visible")
	check(entity_copy.next_upgrade == "next" and #effects == 1,
		"upgrade and technology effect remain when original " .. missing .. " is visible")
end

check_partial("item")
check_partial("recipe")
check_partial("entity")

local visible_copy = {name = "harene-infused-flare-stack", next_upgrade = "next"}
rawset(_G, "data", {raw = {
	["assembling-machine"] = {["flare-stack"] = hidden_base, [visible_copy.name] = visible_copy},
	item = {["flare-stack"] = {name = "flare-stack", hidden = true},
		[visible_copy.name] = {name = visible_copy.name}},
	recipe = {["flare-stack"] = {name = "flare-stack", hidden = true},
		[visible_copy.name] = {name = visible_copy.name}},
	technology = {test = {effects = {{type = "unlock-recipe", recipe = visible_copy.name}}}},
}})
package.loaded["prototypes.fixes.planet-rabbasca.ears_hidden_originals"] = nil
require("prototypes.fixes.planet-rabbasca.ears_hidden_originals").data_final_fixes()
check(visible_copy.hidden == nil and visible_copy.next_upgrade == "next"
	and data.raw.item[visible_copy.name].hidden == nil and data.raw.recipe[visible_copy.name].hidden == nil,
	"a copy without a factoriopedia alternative stays visible")

print("Rabbasca E.A.R.S. hidden originals passed")
