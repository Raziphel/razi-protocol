-- Recipes that other mods build for the hidden Omega packs (prototypes/compatibility/Nexus/nexus_endgame.lua).
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check

local function item(name)
	return {type = "item", name = name, amount = 1}
end
local function unlock(name)
	return {type = "unlock-recipe", recipe = name}
end
local omega, normal = "omega-automation-science-pack", "automation-science-pack"
local raw = support.install({
	[omega] = {ingredients = {item("omega-alloy")}, results = {item(omega)}},
	["void-data-disk-" .. omega] = {enabled = false, ingredients = {item("void-data-disk"), item(omega)}, results = {item("void-data-disk-" .. omega)}},
	["void-disk-refining-" .. omega] = {enabled = false, ingredients = {item("void-data-disk-" .. omega)}, results = {item("void-data-disk-" .. omega)}},
	["void-synthesis-" .. omega] = {enabled = false, ingredients = {item("void-data-disk-" .. omega)}, results = {item(omega)}},
	["upcycling-" .. omega] = {enabled = false, ingredients = {item(omega)}, results = {item(omega)}},
	["void-synthesis-" .. normal] = {enabled = false, ingredients = {item("void-data-disk-" .. normal)}, results = {item(normal)}},
	["pack-from-gears"] = {enabled = false, ingredients = {item("omega-gear")}, results = {item(omega)}},
	["gears-from-pack"] = {enabled = false, ingredients = {item(omega)}, results = {item("omega-gear")}},
	["pack-recycling"] = {hidden = true, ingredients = {item(omega)}, results = {item("omega-alloy")}},
	["fluid-of-the-same-name"] = {enabled = false, ingredients = {{type = "fluid", name = omega, amount = 1}}, results = {item("omega-gear")}},
	["omega-gear"] = {enabled = false, ingredients = {item("omega-alloy")}, results = {item("omega-gear")}},
}, {
	["void-synthesis"] = {name = "void-synthesis", effects = {unlock("void-synthesis-" .. omega), unlock("void-synthesis-" .. normal)}},
	["quality-upcycling"] = {name = "quality-upcycling", effects = {unlock("upcycling-" .. omega), {type = "nothing"}}},
})
raw.tool = {[omega] = {type = "tool", name = omega}, [normal] = {type = "tool", name = normal}}
raw["item-with-tags"] = {["void-data-disk-" .. omega] = {}, ["void-data-disk-" .. normal] = {}}
rawset(_G, "mods", {Nexus = "1.4.1"})

require("prototypes.compatibility.Nexus.nexus_endgame").data_final_fixes()

for _, prefix in ipairs({"", "void-data-disk-", "void-disk-refining-", "void-synthesis-", "upcycling-"}) do
	local recipe = raw.recipe[prefix .. omega]
	check(recipe.hidden == true and recipe.enabled == false, prefix .. omega .. " can still be seen although no Omega pack can be made")
end
check(raw.recipe["pack-from-gears"].hidden and raw.recipe["gears-from-pack"].hidden,
	"A recipe with an Omega pack on one side only can still be seen")
check(raw.recipe["pack-recycling"].enabled == nil, "A recipe that was hidden already was changed")
check(not raw.recipe["fluid-of-the-same-name"].hidden, "A recipe with a fluid of the same name was hidden")
local disk = raw["item-with-tags"]["void-data-disk-" .. omega]
check(disk.hidden == true and disk.hidden_in_factoriopedia == true, "The disk of an Omega pack can still be seen")
check(not raw["item-with-tags"]["void-data-disk-" .. normal].hidden and not raw.recipe["void-synthesis-" .. normal].hidden,
	"The disk or recipe of an ordinary pack was hidden")
check(not raw.recipe["omega-gear"].hidden, "An Omega part that is still used was hidden")
check(#raw.technology["void-synthesis"].effects == 1 and raw.technology["void-synthesis"].effects[1].recipe == "void-synthesis-" .. normal,
	"The technology still unlocks a hidden recipe, or lost another one")
check(not raw.technology["quality-upcycling"].hidden, "A technology with another effect was hidden")
print("test_nexus_omega_recipes: ok")
