-- Ordered owner chains select the first visible member and publish their runtime pairs.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

rawset(_G, "log", function() end)
rawset(_G, "mods", {})

local merges = require("prototypes.compatibility.common.merges.init")
local definitions = require("prototypes.compatibility.common.merges.definitions")
local members = {
	{name = "A", mod = "first-owner"},
	{name = "B", mod = "second-owner"},
	{name = "C", mod = "third-owner"},
}
local source = {items = {}, fluids = {}, chains = {{kind = "items", members = members}}}

local function world(available)
	local raw = {item = {}, fluid = {}, recipe = {}, technology = {}, furnace = {}}
	for _, member in ipairs(members) do
		if available[member.name] then
			raw.item[member.name] = {name = member.name, icon = "__base__/graphics/icons/coal.png", icon_size = 64}
		end
	end
	rawset(_G, "data", {raw = raw})
end

local function signature(active)
	local result = {}
	for _, pair in ipairs(active) do
		result[#result + 1] = pair.from .. "->" .. pair.to
	end
	return table.concat(result, ",")
end

for mask = 0, 7 do
	local available = {
		A = mask % 2 == 1,
		B = math.floor(mask / 2) % 2 == 1,
		C = math.floor(mask / 4) % 2 == 1,
	}
	world(available)
	local visible_members = {}
	for _, member in ipairs(members) do
		if available[member.name] then
			visible_members[#visible_members + 1] = member
		end
	end
	local expected, expected_chain = {}, {}
	for _, member in ipairs(visible_members) do
		expected_chain[#expected_chain + 1] = member.name
	end
	for index = 2, #visible_members do
		expected[#expected + 1] = visible_members[index].name .. "->" .. visible_members[1].name
	end
	table.sort(expected)
	local active = merges.active(source)
	check(signature(active) == table.concat(expected, ","), "wrong owner chain winner for availability mask " .. mask)
	local chain_signature = table.concat(expected_chain, ">")
	for _, pair in ipairs(active) do
		check(pair.kind == "items" and pair.runtime == true, "chain pairs are runtime item pairs")
		check(pair.to == visible_members[1].name and pair.target_mod == visible_members[1].mod,
			"the first visible member owns the chain")
		check(pair.chain == chain_signature, "each pair records the visible chain signature")
	end
	check(#active == math.max(0, #visible_members - 1), "each visible non-winner gets one pair")
end

world({A = true, B = true, C = true})
data.raw.item.A.hidden = true
local hidden_first = merges.active(source)
check(signature(hidden_first) == "C->B", "a hidden first member is skipped when selecting the winner")
check(hidden_first[1].chain == "B>C", "hidden members are omitted from the chain signature")

local original = {
	items = definitions.items,
	fluids = definitions.fluids,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
definitions.items = {}
definitions.fluids = {}
---@diagnostic disable-next-line: assign-type-mismatch
definitions.chains = source.chains
definitions.recipes = {}
definitions.triggers = {}
world({A = true, B = true, C = true})
local function extend(_, prototypes)
	for _, prototype in ipairs(prototypes) do
		data.raw[prototype.type] = data.raw[prototype.type] or {}
		data.raw[prototype.type][prototype.name] = prototype
	end
end
data.extend = extend
merges.data_final_fixes()
local runtime_pairs = data.raw["mod-data"]["razi-merges"].data.runtime_pairs
check(#runtime_pairs == 2, "each non-winner is published for save migration")
check(runtime_pairs[1].kind == "items" and runtime_pairs[1].from == "B"
	and runtime_pairs[2].kind == "items" and runtime_pairs[2].from == "C",
	"runtime pairs sort by kind and source")
check(runtime_pairs[1].to == "A" and runtime_pairs[1].chain == "A>B>C"
	and runtime_pairs[2].chain == "A>B>C", "runtime metadata stores the target and chain signature")

definitions.items = original.items
definitions.fluids = original.fluids
definitions.chains = original.chains
definitions.recipes = original.recipes
definitions.triggers = original.triggers

-- Missing members get hidden holders after audit, while a missing winner does not create one.
local holder_chain = {{kind = "items", members = {
	{name = "winner", mod = "first-owner"},
	{name = "coal-holder", mod = "second-owner", holder = {
		stack_size = 50, fuel_categories = {"chemical"}, fuel_value = "4MJ", weight = 1000,
	}},
}}}
definitions.items = {}
definitions.fluids = {}
---@diagnostic disable-next-line: assign-type-mismatch
definitions.chains = holder_chain
definitions.recipes = {}
definitions.triggers = {}
rawset(_G, "data", {raw = {
	item = {winner = {
		name = "winner", icon = "winner.png", icon_size = 64,
		icons = {{icon = "winner-layer.png", icon_size = 64}},
		localised_name = {"item-name.winner"}, subgroup = "raw-material", order = "a[winner]",
	}},
	fluid = {}, recipe = {}, technology = {}, furnace = {},
}, extend = extend})
check(#merges.active(definitions) == 0, "a missing holder is not part of merges.active or recipe decisions")
merges.data_final_fixes()
local holder = data.raw.item["coal-holder"]
if not holder then
	error("missing generated coal holder")
end
local fuel_categories = assert(holder.fuel_categories)
local icons = assert(holder.icons)
local localised_name = assert(holder.localised_name)
check(holder.hidden and holder.hidden_in_factoriopedia
	and holder.stack_size == 50 and fuel_categories[1] == "chemical"
	and holder.fuel_value == "4MJ" and holder.weight == 1000,
	"a missing member gets a hidden holder with its historical properties")
check(#merges.active(definitions) == 0, "a generated hidden holder stays outside merges.active")
check(icons[1].icon == "winner-layer.png" and localised_name[1] == "item-name.winner"
	and holder.subgroup == "raw-material" and holder.order == "a[winner]",
	"a holder takes its visible winner's identity and placement")
local holder_data = data.raw["mod-data"]["razi-merges"].data
check(#holder_data.holders == 1 and holder_data.holders[1] == "coal-holder",
	"razi-merges lists created holder names")
check(#holder_data.runtime_pairs == 1 and holder_data.runtime_pairs[1].holder == true
	and holder_data.runtime_pairs[1].from == "coal-holder" and holder_data.runtime_pairs[1].to == "winner"
	and holder_data.runtime_pairs[1].chain == "winner",
	"a holder gets a runtime pair without entering the active chain")

rawset(_G, "data", {raw = {
	item = {winner = {name = "winner"}, ["coal-holder"] = {name = "coal-holder", hidden = true}},
	fluid = {}, recipe = {}, technology = {}, furnace = {},
}, extend = extend})
merges.data_final_fixes()
check(data.raw.item["coal-holder"].hidden and #data.raw["mod-data"]["razi-merges"].data.holders == 0,
	"an existing hidden participant does not get a duplicate holder")

rawset(_G, "data", {raw = {item = {}, fluid = {}, recipe = {}, technology = {}, furnace = {}}, extend = extend})
merges.data_final_fixes()
check(data.raw.item["coal-holder"] == nil and #data.raw["mod-data"]["razi-merges"].data.holders == 0,
	"a chain with no visible winner does not create holders")

definitions.items = original.items
definitions.fluids = original.fluids
definitions.chains = original.chains
definitions.recipes = original.recipes
definitions.triggers = original.triggers

local fluorite_chain
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" and chain.members[1].name == "ei-fluorite" then
		fluorite_chain = chain
	end
end
check(fluorite_chain and #fluorite_chain.members == 2,
	"the ESI and 248k fluorite chain is defined")
local fluorite_source = {items = {}, fluids = {}, chains = {fluorite_chain}, recipes = {}, triggers = {}}

local function fluorite_world(esi, redux)
	local raw = {item = {}, fluid = {}, recipe = {}, technology = {}, furnace = {}}
	if esi then
		raw.item["ei-fluorite"] = {name = "ei-fluorite", icon = "ei-fluorite.png", icon_size = 64}
	end
	if redux then
		raw.item.fi_flourite = {name = "fi_flourite", icon = "fi-flourite.png", icon_size = 64}
	end
	rawset(_G, "data", {raw = raw, extend = extend})
	return raw
end

for mask = 0, 3 do
	local esi = mask % 2 == 1
	local redux = math.floor(mask / 2) % 2 == 1
	fluorite_world(esi, redux)
	local active = merges.active(fluorite_source)
	if esi and redux then
		check(#active == 1 and active[1].from == "fi_flourite" and active[1].to == "ei-fluorite"
			and active[1].target_mod == "exotic-space-industries-razi",
			"ESI wins when both fluorite items are present")
	else
		check(#active == 0, "a lone fluorite owner does not create a runtime merge")
	end
end

local actual = {
	items = definitions.items,
	fluids = definitions.fluids,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
definitions.items = {}
definitions.fluids = {}
definitions.recipes = {}
definitions.triggers = {}

local function apply_fluorite_chain(esi, redux)
	local raw = fluorite_world(esi, redux)
	merges.data_final_fixes()
	return raw, raw["mod-data"]["razi-merges"].data
end

local esi_only, esi_data = apply_fluorite_chain(true, false)
check(esi_only.item.fi_flourite and esi_only.item.fi_flourite.hidden
	and esi_only.item.fi_flourite.stack_size == 50 and esi_only.item.fi_flourite.weight == 2000
	and #esi_data.runtime_pairs == 1 and esi_data.runtime_pairs[1].from == "fi_flourite"
	and esi_data.runtime_pairs[1].to == "ei-fluorite" and esi_data.runtime_pairs[1].holder == true,
	"ESI alone creates a 248k holder and keeps ESI as owner")

local redux_only, redux_data = apply_fluorite_chain(false, true)
check(redux_only.item["ei-fluorite"] and redux_only.item["ei-fluorite"].hidden
	and redux_only.item["ei-fluorite"].stack_size == 100 and redux_only.item["ei-fluorite"].weight == nil
	and #redux_data.runtime_pairs == 1 and redux_data.runtime_pairs[1].from == "ei-fluorite"
	and redux_data.runtime_pairs[1].to == "fi_flourite" and redux_data.runtime_pairs[1].holder == true,
	"248k alone creates an ESI holder and keeps 248k as owner")

local both_items, both_data = apply_fluorite_chain(true, true)

check(not both_items.item["ei-fluorite"].hidden and both_items.item.fi_flourite.hidden
	and #both_data.holders == 0 and #both_data.runtime_pairs == 1
	and both_data.runtime_pairs[1].from == "fi_flourite" and both_data.runtime_pairs[1].to == "ei-fluorite",
	"the 248k item retires into ESI and publishes one migration")

local no_items, no_data = apply_fluorite_chain(false, false)
check(no_items.item["ei-fluorite"] == nil and no_items.item.fi_flourite == nil
	and #no_data.holders == 0 and #no_data.runtime_pairs == 0,
	"no fluorite owner creates no holder or migration")

definitions.items = actual.items
definitions.fluids = actual.fluids
definitions.chains = actual.chains
definitions.recipes = actual.recipes
definitions.triggers = actual.triggers

print("test_merges_chains: ok")
