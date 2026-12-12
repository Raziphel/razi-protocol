---@diagnostic disable: need-check-nil, missing-fields, undefined-field, inject-field, assign-type-mismatch
-- Section 1 of pass 2: charged stun grenades share the ESI capsule and recycling route.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function read(path)
	local file = assert(io.open(path, "r"))
	local value = file:read("*a")
	file:close()
	return value
end

local definitions = require("prototypes.compatibility.common.merges.definitions")
local source = require("prototypes.compatibility.common.merges.definitions_pass2")
local chain
for _, candidate in ipairs(source.chains) do
	if candidate.members[1].name == "ei-charged-grenade" then chain = candidate end
end
check(chain and #chain.members == 2 and chain.members[2].name == "el_grenade",
	"ESI must own the conditional grenade chain")
check(chain.members[1].mod == "exotic-space-industries-razi" and chain.members[2].mod == "248k-Redux",
	"both grenade chain endpoints must name their owning mod")
check(chain.members[1].holder.type == "capsule", "the absent ESI endpoint must return as a capsule holder")
local grenade_recipe_decision = source.recipes.el_grenade
check(grenade_recipe_decision and grenade_recipe_decision.when_mod == "248k-Redux"
	and grenade_recipe_decision.when_from == "el_grenade" and grenade_recipe_decision.when_kind == "items"
	and grenade_recipe_decision.decision == "keep", "the 248k grenade recipe must remain available after the item merge")

local merges = require("prototypes.compatibility.common.merges.init")
local saved = {items = definitions.items, fluids = definitions.fluids, chains = definitions.chains,
	recipes = definitions.recipes, triggers = definitions.triggers}
definitions.items, definitions.fluids, definitions.chains = {}, {}, {chain}
definitions.recipes, definitions.triggers = {el_grenade = grenade_recipe_decision}, {}
local function extend(data_object, prototypes)
	for _, prototype in ipairs(prototypes) do
		data_object.raw[prototype.type] = data_object.raw[prototype.type] or {}
		data_object.raw[prototype.type][prototype.name] = prototype
	end
end
local merge_warnings = {}
log = function(message)
	if message:find("warning: merge", 1, true) then merge_warnings[#merge_warnings + 1] = message end
end
local function merge_world(esi)
	local raw = {item = {}, capsule = {}, fluid = { },
		recipe = {el_grenade = {name = "el_grenade", ingredients = {{type = "item", name = "grenade", amount = 2}},
			results = {{type = "item", name = "el_grenade", amount = 1}}}}, technology = {}, furnace = {}}
	if esi then raw.capsule["ei-charged-grenade"] = {name = "ei-charged-grenade", icon = "ei.png", icon_size = 64,
		capsule_action = {type = "use-on-self"}} end
	raw.capsule.el_grenade = {name = "el_grenade", icon = "el.png", icon_size = 64,
		capsule_action = {type = "use-on-self"}}
	data = {raw = raw, extend = extend}
	return raw
end
mods = { ["exotic-space-industries-razi"] = true, ["248k-Redux"] = true }
local merged = merge_world(true)
local active = merges.active(definitions)
check(#active == 1 and active[1].from == "el_grenade" and active[1].to == "ei-charged-grenade",
	"the active chain must merge the 248k capsule into ESI")
merges.data_final_fixes()
check(#merge_warnings == 0, "the grenade recipe must pass the merge audit: " .. table.concat(merge_warnings, "; "))
check(merged.capsule.el_grenade.hidden and #merged["mod-data"]["razi-merges"].data.runtime_pairs == 1,
	"the source capsule is hidden and the save migration is published")
check(merged.recipe.el_grenade.results[1].name == "ei-charged-grenade",
	"the 248k production recipe stays available and yields the ESI capsule")
local fallback = merge_world(false)
merges.data_final_fixes()
local holder = fallback.capsule["ei-charged-grenade"]
local runtime_pairs = fallback["mod-data"]["razi-merges"].data.runtime_pairs
check(holder and holder.hidden and holder.capsule_action.type == "use-on-self",
	"without ESI the engine creates a capsule holder with the 248k capsule action")
check(#runtime_pairs == 1 and runtime_pairs[1].from == "ei-charged-grenade"
	and runtime_pairs[1].to == "el_grenade", "the runtime holder routes saved ESI capsules back to 248k")
definitions.items, definitions.fluids, definitions.chains = saved.items, saved.fluids, saved.chains
definitions.recipes, definitions.triggers = saved.recipes, saved.triggers

local locales = {
	{"locale/ru/distinct-names.cfg", "technology-name", "el_grenade_tech", "Оглушающие гранаты из заряженного кристалла"},
	{"locale/en/distinct-names.cfg", "technology-name", "el_grenade_tech", "Stun grenades from charged crystal"},
	{"locale/ru/distinct-names.cfg", "recipe-name", "el_grenade", "Оглушающая граната из заряженного кристалла"},
	{"locale/en/distinct-names.cfg", "recipe-name", "el_grenade", "Stun grenade from charged crystal"},
}
for _, expected in ipairs(locales) do
	local found = false
	local section
	for line in read(expected[1]):gmatch("[^\n]+") do
		section = line:match("^%[(.-)%]$") or section
		if section == expected[2] and line == expected[3] .. "=" .. expected[4] then found = true end
	end
	check(found, expected[3] .. " locale is missing or incorrect in " .. expected[1])
end

local distinct_names = require("prototypes.compatibility.common.distinct_localised_names")
mods = { ["exotic-space-industries-razi"] = true, ["248k-Redux"] = true }
data = {raw = {recipe = {el_grenade = {localised_name = {"item-name.el_grenade"}}}, technology = {}}}
distinct_names.data_final_fixes()
check(data.raw.recipe.el_grenade.localised_name[1] == "recipe-name.el_grenade",
	"the 248k recipe must use its distinct recipe name after the item merge")
data.raw.recipe.el_grenade.localised_name = {"recipe-name.some-other-mod"}
distinct_names.data_final_fixes()
check(data.raw.recipe.el_grenade.localised_name[1] == "recipe-name.some-other-mod",
	"the recipe name override must preserve names that do not match the expected source key")

local grenade_icons = require("prototypes.ui.distinct_icons.grenade_technologies")
data = {raw = {
	technology = {
		["ei-charged-grenade"] = {icon = "esi-tech.png", icon_size = 128},
		el_grenade_tech = {icons = {{icon = "248k-tech.png", icon_size = 256}}},
	},
	item = {
		["ei-energy-crystal"] = {icon = "ei-crystal.png", icon_size = 64},
		el_energy_crystal_charged = {icon = "248k-crystal.png", icon_size = 64},
	},
}}
grenade_icons.data_updates()
local esi_tech_icons = data.raw.technology["ei-charged-grenade"].icons
local redux_tech_icons = data.raw.technology.el_grenade_tech.icons
check(#esi_tech_icons == 2 and esi_tech_icons[2].icon == "ei-crystal.png"
	and esi_tech_icons[2].scale == 1.125 and esi_tech_icons[2].shift[1] == 36
	and esi_tech_icons[2].shift[2] == -36, "the ESI tech must receive its crystal badge at the approved offset")
check(#redux_tech_icons == 2 and redux_tech_icons[2].icon == "248k-crystal.png",
	"the 248k tech must receive its charged-crystal badge")
mods = { ["exotic-space-industries-razi"] = true }
data.raw.technology["ei-charged-grenade"].icons = nil
grenade_icons.data_updates()
check(data.raw.technology["ei-charged-grenade"].icons == nil,
	"the ESI-only technology icon must stay unchanged when 248k is absent")

local grenade_balance = require("prototypes.balance.exotic-space-industries-razi.grenades")
mods = { ["exotic-space-industries-razi"] = true, ["248k-Redux"] = true }
local pulse = {type = "damage", damage = {type = "explosion", amount = 20}}
data = {raw = {
	projectile = { ["ei-charged-grenade"] = {action = {action_delivery = {target_effects = {pulse}}}} },
	recipe = {
		["ei-charged-grenade-recycling"] = {ingredients = {}, results = {{name = "plastic-bar"}}},
		["el_grenade-recycling"] = {enabled = true}, ["el_grenade-macerating"] = {enabled = true},
	},
}}
grenade_balance.data_final_fixes()
check(pulse.damage.amount == 40, "the second ESI pulse must match 248k's 40 explosive damage")
local recycling = data.raw.recipe["ei-charged-grenade-recycling"]
check(#recycling.ingredients == 1 and recycling.ingredients[1].name == "ei-charged-grenade"
	and #recycling.results == 1 and recycling.results[1].name == "grenade"
	and recycling.results[1].independent_probability == 0.25 and recycling.main_product == "grenade"
	and recycling.allow_productivity == false,
	"the shared recycling recipe must return one ordinary grenade at 25 percent without productivity")
check(data.raw.recipe["el_grenade-recycling"].hidden and data.raw.recipe["el_grenade-recycling"].enabled == false
	and data.raw.recipe["el_grenade-macerating"].hidden and data.raw.recipe["el_grenade-macerating"].enabled == false,
	"the 248k recycling and macerating recipes must be hidden in the joint mod set")
mods = { ["exotic-space-industries-razi"] = true }
pulse.damage.amount = 20
grenade_balance.data_final_fixes()
check(pulse.damage.amount == 20, "the ESI-only projectile balance must remain unchanged")

print("test_merged_dupes_pass2_b: ok (grenades)")
