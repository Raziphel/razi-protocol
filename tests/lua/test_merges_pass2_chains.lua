---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field, assign-type-mismatch, param-type-mismatch
-- The second-pass ingot chains keep both recipe routes and preserve old inventories.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local merges = require("prototypes.compatibility.common.merges.init")
local definitions = require("prototypes.compatibility.common.merges.definitions")
local originals = {
	items = definitions.items,
	fluids = definitions.fluids,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}

local ingots = {
	{
		owner = "ei-gold-ingot", holder = "fu_gold_ingot", plate_recipe = "fu_gold_plate", plate_item = "fi_gold",
		ru = "Золотой слиток", en = "Gold ingot",
		recipes = {
			{"ei-cast-gold-ingot", "Литой золотой слиток", "Cast gold ingot"},
			{"ei-gold-ingot", "Золотой слиток из кусков", "Gold ingot from chunks"},
			{"ei-gold-ingot-metalworks", "Золотой слиток из кусков", "Gold ingot from chunks"},
			{"ei-gold-ingot-pure-smelting", "Слиток промытого золота", "Washed gold ingot"},
		},
	},
	{
		owner = "ei-lead-ingot", holder = "fu_lead_ingot", plate_recipe = "fu_lead_plate", plate_item = "fu_lead",
		ru = "Свинцовый слиток", en = "Lead ingot",
		recipes = {
			{"ei-cast-lead-ingot", "Литой свинцовый слиток", "Cast lead ingot"},
			{"ei-lead-ingot", "Свинцовый слиток из кусков", "Lead ingot from chunks"},
			{"ei-lead-ingot-metalworks", "Свинцовый слиток из кусков", "Lead ingot from chunks"},
			{"ei-lead-ingot-pure-smelting", "Слиток промытого свинца", "Washed lead ingot"},
		},
	},
	{
		owner = "ei-neodym-ingot", holder = "fu_neodym_ingot", plate_recipe = "fu_neodym_plate", plate_item = "fi_neodym",
		ru = "Неодимовый слиток", en = "Neodymium ingot",
		recipes = {
			{"ei-cast-neodym-ingot", "Литой неодимовый слиток", "Cast neodymium ingot"},
			{"ei-neodym-ingot", "Неодимовый слиток из кусков", "Neodymium ingot from chunks"},
			{"ei-neodym-ingot-metalworks", "Неодимовый слиток из кусков", "Neodymium ingot from chunks"},
		},
	},
}

local expected_chain_by_owner = {}
for _, ingot in ipairs(ingots) do
	expected_chain_by_owner[ingot.owner] = ingot
end

local function pass2_chains()
	local found = {}
	for _, chain in ipairs(originals.chains) do
		if chain.kind == "items" and chain.members and expected_chain_by_owner[chain.members[1].name] then
			found[chain.members[1].name] = chain
		end
	end
	return found
end

local chains = pass2_chains()
for _, ingot in ipairs(ingots) do
	local chain = chains[ingot.owner]
	check(chain ~= nil, ingot.owner .. " is missing from definitions.chains")
	check(#chain.members == 2, ingot.owner .. " chain must have two participants")
	check(chain.members[1].name == ingot.owner and chain.members[1].mod == "exotic-space-industries-razi",
		ingot.owner .. " must be the first chain owner")
	check(chain.members[1].holder.stack_size == 100 and chain.members[1].holder.weight == nil,
		ingot.owner .. " holder must keep ESI's 100 stack and default weight")
	check(chain.members[2].name == ingot.holder and chain.members[2].mod == "248k-Redux",
		ingot.holder .. " must follow the ESI owner")
	check(chain.members[2].holder.stack_size == 100 and chain.members[2].holder.weight == 2000,
		ingot.holder .. " holder must keep 248k's 100 stack and 2 kg weight")
	check(chain.migration == nil, ingot.owner .. " must use the runtime chain, not a JSON migration")
end

for _, ingot in ipairs(ingots) do
	for _, recipe in ipairs({ingot.holder, ingot.plate_recipe}) do
		local decision = originals.recipes[recipe]
		check(decision and decision.when_mod == "248k-Redux" and decision.when_from == ingot.holder
			and decision.decision == "keep", recipe .. " must stay with the active 248k ingot")
	end
	check(originals.recipes[ingot.owner] == nil,
		ingot.owner .. " ESI smelting recipe must not get a redundant audit decision")
end

local function locale_has(path, section, key, value)
	local file = assert(io.open(path, "r"))
	local current_section
	for line in file:lines() do
		local found_section = line:match("^%[(.-)%]$")
		if found_section then
			current_section = found_section
		elseif current_section == section and line == key .. "=" .. value then
			file:close()
			return true
		end
	end
	file:close()
	return false
end

for _, ingot in ipairs(ingots) do
	check(locale_has("locale/ru/distinct-names.cfg", "item-name", ingot.owner, ingot.ru),
		ingot.owner .. " RU name must match the approved table")
	check(locale_has("locale/en/distinct-names.cfg", "item-name", ingot.owner, ingot.en),
		ingot.owner .. " EN name must match the approved table")
	check(locale_has("locale/ru/distinct-names.cfg", "item-name", ingot.holder, ingot.ru),
		ingot.holder .. " RU holder name must match the approved table")
	check(locale_has("locale/en/distinct-names.cfg", "item-name", ingot.holder, ingot.en),
		ingot.holder .. " EN holder name must match the approved table")
	for _, recipe in ipairs(ingot.recipes) do
		check(locale_has("locale/ru/distinct-names.cfg", "recipe-name", recipe[1], recipe[2]),
			recipe[1] .. " RU name must match the approved table")
		check(locale_has("locale/en/distinct-names.cfg", "recipe-name", recipe[1], recipe[3]),
			recipe[1] .. " EN name must match the approved table")
	end
	local transition = "razi-convert-" .. ingot.holder:gsub("_", "-")
	check(locale_has("locale/ru/compat.cfg", "recipe-name", transition,
		"Переделать старый " .. (ingot.owner == "ei-gold-ingot" and "золотой" or
			(ingot.owner == "ei-lead-ingot" and "свинцовый" or "неодимовый")) .. " слиток"),
		transition .. " RU name must match the approved table")
	check(locale_has("locale/en/compat.cfg", "recipe-name", transition,
		"Convert old " .. (ingot.owner == "ei-gold-ingot" and "gold" or
			(ingot.owner == "ei-lead-ingot" and "lead" or "neodymium")) .. " ingot"),
		transition .. " EN name must match the approved table")
end

check(locale_has("locale/ru/compat.cfg", "recipe-description", "razi-convert-shared-item",
	"Переделывает предмет из старого сейва в общий предмет."), "RU transition description must be generic")
check(locale_has("locale/en/compat.cfg", "recipe-description", "razi-convert-shared-item",
	"Converts an item from an old save into the shared item."), "EN transition description must be generic")

local recipe_decisions = {}
for _, ingot in ipairs(ingots) do
	recipe_decisions[ingot.holder] = originals.recipes[ingot.holder]
	recipe_decisions[ingot.plate_recipe] = originals.recipes[ingot.plate_recipe]
end
recipe_decisions.fu_lead_ore = originals.recipes.fu_lead_ore

definitions.items = {}
definitions.fluids = {}
definitions.chains = {}
for _, ingot in ipairs(ingots) do
	definitions.chains[#definitions.chains + 1] = chains[ingot.owner]
end
definitions.recipes = recipe_decisions
definitions.triggers = {}

local lead_ore_chain
for _, chain in ipairs(originals.chains) do
	if chain.kind == "items" and chain.members[1].name == "lead-ore" then
		lead_ore_chain = chain
		break
	end
end
check(lead_ore_chain ~= nil, "lead-ore chain is missing from definitions.chains")

local function item(name, stack_size, weight)
	return {
		name = name,
		icon = name .. ".png",
		icon_size = 64,
		localised_name = {"item-name." .. name},
		stack_size = stack_size,
		weight = weight,
	}
end

local function recipe(name, ingredients, results)
	return {
		name = name,
		ingredients = ingredients,
		results = results,
		categories = {"crafting"},
		enabled = false,
	}
end

local function world(esi, redux, bzlead)
	definitions.chains = {}
	for _, ingot in ipairs(ingots) do
		definitions.chains[#definitions.chains + 1] = chains[ingot.owner]
	end
	local raw = {item = {}, fluid = {}, recipe = {}, technology = {}, furnace = {}}
	local current_mods = {}
	if esi then
		current_mods["exotic-space-industries-razi"] = "1.1.3"
	end
	if redux then
		current_mods["248k-Redux"] = "2.1.53"
	end
	if bzlead then
		current_mods.bzlead = "1.1.0"
	end
	rawset(_G, "mods", current_mods)
	local logs = {}
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)

	for _, ingot in ipairs(ingots) do
		if esi then
			raw.item[ingot.owner] = item(ingot.owner, 100)
			for _, recipe_name in ipairs(ingot.recipes) do
				raw.recipe[recipe_name[1]] = recipe(recipe_name[1], {}, {
					{type = "item", name = ingot.owner, amount = 1},
				})
			end
		end
		if redux then
			raw.item[ingot.holder] = item(ingot.holder, 100, 2000)
			raw.recipe[ingot.holder] = recipe(ingot.holder, {
				{type = "fluid", name = "molten-" .. ingot.holder, amount = 175},
			}, {
				{type = "item", name = ingot.holder, amount = 1},
			})
			raw.recipe[ingot.plate_recipe] = recipe(ingot.plate_recipe, {
				{type = "item", name = ingot.holder, amount = 1},
			}, {
				{type = "item", name = ingot.plate_item, amount = 2},
			})
		end
	end
	if redux or bzlead then
		definitions.chains[#definitions.chains + 1] = lead_ore_chain
		if bzlead then raw.item["lead-ore"] = item("lead-ore", 50, 4500) end
		if redux then
			raw.item.fu_lead_ore = item("fu_lead_ore", 100, 4000)
			raw.recipe.fu_lead_ore = recipe("fu_lead_ore", {}, {{type = "item", name = "fu_lead_ore", amount = 1}})
		end
	end

	local data_object = {raw = raw}
	function data_object:extend(prototypes)
		for _, prototype in ipairs(prototypes) do
			self.raw[prototype.type] = self.raw[prototype.type] or {}
			self.raw[prototype.type][prototype.name] = prototype
		end
	end
	rawset(_G, "data", data_object)
	merges.data_final_fixes()
	for _, message in ipairs(logs) do
		check(not message:find("warning: merge", 1, true), "merge audit warned: " .. message)
	end
	return raw, logs
end

local function runtime_pair(mod_data, from)
	for _, pair in ipairs(mod_data.runtime_pairs) do
		if pair.from == from then
			return pair
		end
	end
	return nil
end

local both = world(true, true, true)
local both_data = both["mod-data"]["razi-merges"].data
check(#both_data.runtime_pairs == #ingots + 1 and #both_data.holders == 0,
	"both mods publish the three ingot migrations and the lead-ore migration")
for _, ingot in ipairs(ingots) do
	check(not both.item[ingot.owner].hidden and both.item[ingot.holder].hidden,
		ingot.owner .. " must own the visible shared item")
	local pair = runtime_pair(both_data, ingot.holder)
	check(pair and pair.to == ingot.owner and pair.holder ~= true,
		ingot.holder .. " must migrate to ESI without a holder")
	check(not both.recipe[ingot.holder].hidden and not both.recipe[ingot.plate_recipe].hidden,
		ingot.holder .. " 248k ingot and plate recipes must remain available")
	check(both.recipe[ingot.holder].results[1].name == ingot.owner,
		ingot.holder .. " ingot recipe must produce the owner")
	check(both.recipe[ingot.plate_recipe].ingredients[1].name == ingot.owner,
		ingot.plate_recipe .. " must consume the owner")
	for _, recipe_name in ipairs(ingot.recipes) do
		check(not both.recipe[recipe_name[1]].hidden,
			recipe_name[1] .. " ESI recipe must remain available without an audit decision")
	end
	local transition_name = "razi-convert-" .. ingot.holder:gsub("_", "-")
	local transition = both.recipe[transition_name]
	check(transition and not transition.hidden and transition.hide_from_player_crafting == true,
		transition_name .. " must stay out of player crafting when both mods are installed")
	check(transition.localised_name[1] == "recipe-name." .. transition_name
		and transition.localised_description[1] == "recipe-description.razi-convert-shared-item",
		transition_name .. " must use its approved name and shared description")
end
check(not both.item["lead-ore"].hidden and both.item.fu_lead_ore.hidden,
	"bzlead must own the visible shared lead ore")
local lead_ore_pair = runtime_pair(both_data, "fu_lead_ore")
check(lead_ore_pair and lead_ore_pair.to == "lead-ore" and not lead_ore_pair.holder,
	"248k lead ore must migrate to bzlead")
check(both.recipe.fu_lead_ore.enabled == false and not both.recipe.fu_lead_ore.hidden,
	"fu_lead_ore recipe must stay disabled and visible as in the source mod")

local esi_only = world(true, false)
local esi_data = esi_only["mod-data"]["razi-merges"].data
check(#esi_data.runtime_pairs == #ingots and #esi_data.holders == #ingots,
	"ESI alone creates one 248k holder and runtime pair per ingot")
for _, ingot in ipairs(ingots) do
	local holder = esi_only.item[ingot.holder]
	local pair = runtime_pair(esi_data, ingot.holder)
	check(holder and holder.hidden and holder.stack_size == 100 and holder.weight == 2000,
		ingot.holder .. " holder must preserve 248k properties after 248k is removed")
	check(pair and pair.to == ingot.owner and pair.holder == true,
		"ESI-only mod-data must return " .. ingot.holder .. " to its owner")
	check(esi_only.recipe["razi-convert-" .. ingot.holder:gsub("_", "-")] == nil,
		"ESI alone must not create a transition recipe for an absent 248k item")
end

local redux_only = world(false, true, false)
local redux_data = redux_only["mod-data"]["razi-merges"].data
check(#redux_data.runtime_pairs == #ingots + 1 and #redux_data.holders == #ingots + 1,
	"248k alone creates holders and runtime pairs for ingots and lead ore (pairs=" .. #redux_data.runtime_pairs
		.. ", holders=" .. #redux_data.holders .. ")")
check(not redux_only.item.fu_lead_ore.hidden and redux_only.recipe.fu_lead_ore.enabled == false,
	"without bzlead, fu_lead_ore remains the visible, unavailable lead-ore item")
local fu_lead_ore_pair = runtime_pair(redux_data, "lead-ore")
check(fu_lead_ore_pair and fu_lead_ore_pair.to == "fu_lead_ore" and fu_lead_ore_pair.holder == true,
	"248k alone must preserve lead-ore saves through a holder")
check(redux_only.item["lead-ore"].hidden and redux_only.item["lead-ore"].stack_size == 50
	and redux_only.item["lead-ore"].weight == 4500,
	"248k alone must create the bzlead holder with source properties")
for _, ingot in ipairs(ingots) do
	local holder = redux_only.item[ingot.owner]
	local pair = runtime_pair(redux_data, ingot.owner)
	check(holder and holder.hidden and holder.stack_size == 100 and holder.weight == nil,
		ingot.owner .. " holder must preserve ESI properties after ESI is removed")
	check(pair and pair.to == ingot.holder and pair.holder == true,
		"248k-only mod-data must return " .. ingot.owner .. " to 248k")
	check(redux_only.recipe["razi-convert-" .. ingot.holder:gsub("_", "-")] == nil,
		"248k alone must not create a transition recipe for an absent ESI item")
	check(not redux_only.recipe[ingot.holder].hidden and not redux_only.recipe[ingot.plate_recipe].hidden,
		"248k-only recipe routes must remain available")
end

local bzlead_only = world(false, false, true)
local bzlead_data = bzlead_only["mod-data"]["razi-merges"].data
local bzlead_pair = runtime_pair(bzlead_data, "fu_lead_ore")
check(bzlead_pair and bzlead_pair.to == "lead-ore" and bzlead_pair.holder == true,
	"bzlead alone must preserve 248k lead-ore saves through a holder")
check(bzlead_only.item.fu_lead_ore.hidden and bzlead_only.item.fu_lead_ore.stack_size == 100
	and bzlead_only.item.fu_lead_ore.weight == 4000,
	"bzlead alone must create the 248k lead-ore holder with source properties")

local no_mods = world(false, false)
local no_mod_data = no_mods["mod-data"]["razi-merges"].data
check(#no_mod_data.runtime_pairs == 0 and #no_mod_data.holders == 0,
	"without ESI and 248k there are no ingot migrations or holders")

local sand_pair
for _, pair in ipairs(originals.items) do
	if pair.from == "ei-sand" and pair.to == "kr-sand" then
		sand_pair = pair
		break
	end
end
check(sand_pair and sand_pair.stack == "max", "the ESI and K2 sand merge must select the larger stack")

definitions.items = {sand_pair}
definitions.fluids = {}
definitions.chains = {}
definitions.recipes = { ["ei-sand"] = originals.recipes["ei-sand"] }
definitions.triggers = {}
rawset(_G, "mods", { ["exotic-space-industries-razi"] = "1.1.3", Krastorio2 = "2.0.0" })
local sand_raw = {item = {
	["ei-sand"] = item("ei-sand", 500),
	["kr-sand"] = item("kr-sand", 200),
}, fluid = {}, recipe = {
	["ei-sand"] = recipe("ei-sand", {{type = "item", name = "stone", amount = 5}}, {
		{type = "item", name = "ei-sand", amount = 10},
	}),
}, technology = {}, furnace = {}}
local sand_data = {raw = sand_raw}
function sand_data:extend(prototypes)
	for _, prototype in ipairs(prototypes) do
		self.raw[prototype.type] = self.raw[prototype.type] or {}
		self.raw[prototype.type][prototype.name] = prototype
	end
end
rawset(_G, "data", sand_data)
merges.data_final_fixes()
check(sand_raw.item["kr-sand"].stack_size == 500,
	"merged sand keeps the larger ESI 500-item stack")

definitions.items = originals.items
definitions.fluids = originals.fluids
definitions.chains = originals.chains
definitions.recipes = originals.recipes
definitions.triggers = originals.triggers

print("test_merges_pass2_chains: ok")
