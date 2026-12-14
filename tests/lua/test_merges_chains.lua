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

-- 248k's fluorite recipe keeps its item while 248k retires into ESI; with 248k alone it owns the chain, so the
-- decision must not stay switched on for a recipe that touches no active from (the audit reports that).
definitions.recipes = {fi_flourite = actual.recipes.fi_flourite}
-- the audit names an active pair in its warning, so the world needs one that has nothing to do with fluorite
---@diagnostic disable-next-line: assign-type-mismatch
definitions.items = {{from = "unrelated-old", to = "unrelated-new"}}
local fluorite_warnings = {}
rawset(_G, "log", function(line)
	if line:find("warning: merge", 1, true) then
		fluorite_warnings[#fluorite_warnings + 1] = line
	end
end)
for _, esi in ipairs({false, true}) do
	local raw = fluorite_world(esi, true)
	raw.item["unrelated-old"] = {name = "unrelated-old", icon = "old.png", icon_size = 64}
	raw.item["unrelated-new"] = {name = "unrelated-new", icon = "new.png", icon_size = 64}
	raw.recipe.fi_flourite = {type = "recipe", name = "fi_flourite",
		ingredients = {{type = "fluid", name = "el_dirty_water", amount = 50}},
		results = {{type = "fluid", name = "water", amount = 50}, {type = "item", name = "fi_flourite", amount = 1}}}
	rawset(_G, "mods", esi and {["248k-Redux"] = "2.1.53", ["exotic-space-industries-razi"] = "1.1.4"}
		or {["248k-Redux"] = "2.1.53"})
	fluorite_warnings = {}
	merges.data_final_fixes()
	check(#fluorite_warnings == 0, "248k's fluorite recipe decision must pass the merge audit "
		.. (esi and "with ESI" or "without ESI") .. ": " .. tostring(fluorite_warnings[1]))
	check(not raw.recipe.fi_flourite.hidden, "248k's fluorite recipe stays available")
	check(raw.recipe.fi_flourite.results[2].name == (esi and "ei-fluorite" or "fi_flourite"),
		"248k's fluorite recipe makes the owner's item")
end
rawset(_G, "log", function() end)
rawset(_G, "mods", {})
definitions.recipes = {}

definitions.items = actual.items
definitions.fluids = actual.fluids
definitions.chains = actual.chains
definitions.recipes = actual.recipes
definitions.triggers = actual.triggers

local plutonium_238_chain
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" and chain.members[1].name == "plutonium-238" then
		plutonium_238_chain = chain
	end
end
check(plutonium_238_chain and #plutonium_238_chain.members == 2,
	"the Cerys and Skewer plutonium-238 chain is defined")
local pu238_chain = plutonium_238_chain --[[@as any]]

local plutonium_238_source = {items = {}, fluids = {}, chains = {pu238_chain}, recipes = {}, triggers = {}}

local function plutonium_238_world(cerys, skewer)
	local raw = {item = {}, fluid = {ske_plutonium_238 = {name = "ske_plutonium_238"}}, recipe = {},
		technology = {}, furnace = {}}
	if cerys then
		raw.item["plutonium-238"] = {
			name = "plutonium-238", icon = "cerys-pu238.png", icon_size = 64, stack_size = 200, weight = 10000,
		}
	end
	if skewer then
		raw.item.ske_plutonium_238 = {
			name = "ske_plutonium_238", icon = "skewer-pu238.png", icon_size = 64, stack_size = 100, weight = 50000,
		}
	end
	rawset(_G, "data", {raw = raw, extend = extend})
	return raw
end

for mask = 0, 3 do
	local cerys = mask % 2 == 1
	local skewer = math.floor(mask / 2) % 2 == 1
	plutonium_238_world(cerys, skewer)
	local active, active_chains = merges.active(plutonium_238_source)
	if cerys and skewer then
		check(#active == 1 and active[1].kind == "items" and active[1].from == "ske_plutonium_238"
			and active[1].to == "plutonium-238" and active[1].target_mod == "Cerys-Moon-of-Fulgora",
			"Cerys wins the item chain when both isotopes are present")
	elseif cerys or skewer then
		local expected_winner = cerys and "plutonium-238" or "ske_plutonium_238"
		check(#active == 0 and #active_chains == 1 and active_chains[1].members[1].name == expected_winner,
			"the only installed plutonium-238 item owner stays the chain winner")
	else
		check(#active == 0 and #active_chains == 0,
			"the same-named fluid alone does not activate the plutonium-238 item chain")
	end
end

local plutonium_238_actual = {
	items = definitions.items,
	fluids = definitions.fluids,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
local plutonium_238_decisions = {}
for _, name in ipairs({"ske_plutonium_238", "ske_plutonium_238_fluid", "ske_plutonium_238_reform"}) do
	plutonium_238_decisions[name] = plutonium_238_actual.recipes[name]
end
definitions.items = {}
definitions.fluids = {}
---@diagnostic disable-next-line: assign-type-mismatch
definitions.chains = {pu238_chain}
definitions.recipes = plutonium_238_decisions
definitions.triggers = {}
rawset(_G, "mods", {skewer_shattered_planet = "1.0.42"})

local function apply_plutonium_238_chain(cerys, skewer)
	local raw = plutonium_238_world(cerys, skewer)
	merges.data_final_fixes()
	return raw, raw["mod-data"]["razi-merges"].data
end

local cerys_only, cerys_data = apply_plutonium_238_chain(true, false)
check(cerys_only.item.ske_plutonium_238.hidden and cerys_only.item.ske_plutonium_238.stack_size == 100
	and cerys_only.item.ske_plutonium_238.weight == 50000
	and #cerys_data.runtime_pairs == 1 and cerys_data.runtime_pairs[1].from == "ske_plutonium_238"
	and cerys_data.runtime_pairs[1].to == "plutonium-238" and cerys_data.runtime_pairs[1].holder == true,
	"Cerys alone creates the historical Skewer item holder")

local skewer_only, skewer_data = apply_plutonium_238_chain(false, true)
check(skewer_only.item["plutonium-238"].hidden and skewer_only.item["plutonium-238"].stack_size == 200
	and skewer_only.item["plutonium-238"].weight == 10000
	and #skewer_data.runtime_pairs == 1 and skewer_data.runtime_pairs[1].from == "plutonium-238"
	and skewer_data.runtime_pairs[1].to == "ske_plutonium_238" and skewer_data.runtime_pairs[1].holder == true,
	"Skewer alone creates the historical Cerys item holder")

local both_plutonium_238 = plutonium_238_world(true, true)
local function item_entry(name, amount)
	return {type = "item", name = name, amount = amount or 1}
end
local function fluid_entry(name, amount)
	return {type = "fluid", name = name, amount = amount or 100}
end
both_plutonium_238.recipe = {
	ske_plutonium_238 = {
		name = "ske_plutonium_238", ingredients = {item_entry("ske_plutonium_238_tiny", 10)},
		results = {item_entry("ske_plutonium_238")},
	},
	ske_plutonium_238_fluid = {
		name = "ske_plutonium_238_fluid", ingredients = {item_entry("ske_plutonium_238")},
		results = {fluid_entry("ske_plutonium_238")},
	},
	ske_plutonium_238_reform = {
		name = "ske_plutonium_238_reform", ingredients = {fluid_entry("ske_plutonium_238")},
		results = {item_entry("ske_plutonium_238")},
	},
	["plutonium-238-recycling"] = {
		name = "plutonium-238-recycling", ingredients = {item_entry("plutonium-238")},
		results = {item_entry("stone")}, categories = {"recycling"},
	},
	["ske_plutonium_238-recycling"] = {
		name = "ske_plutonium_238-recycling", ingredients = {item_entry("ske_plutonium_238")},
		results = {item_entry("stone")}, categories = {"recycling"},
	},
}
both_plutonium_238.furnace = {recycler = {crafting_categories = {"recycling"}}}
local _, both_pu238_data = (function()
	merges.data_final_fixes()
	return both_plutonium_238, both_plutonium_238["mod-data"]["razi-merges"].data
end)()
check(both_plutonium_238.item.ske_plutonium_238.hidden == true
	and both_plutonium_238.item["plutonium-238"].hidden ~= true,
	"the visible Cerys isotope owns the shared item chain")
check(both_plutonium_238.recipe.ske_plutonium_238.results[1].name == "plutonium-238"
	and both_plutonium_238.recipe.ske_plutonium_238_fluid.ingredients[1].type == "item"
	and both_plutonium_238.recipe.ske_plutonium_238_fluid.ingredients[1].name == "plutonium-238"
	and both_plutonium_238.recipe.ske_plutonium_238_fluid.results[1].type == "fluid"
	and both_plutonium_238.recipe.ske_plutonium_238_fluid.results[1].name == "ske_plutonium_238"
	and both_plutonium_238.recipe.ske_plutonium_238_reform.ingredients[1].type == "fluid"
	and both_plutonium_238.recipe.ske_plutonium_238_reform.ingredients[1].name == "ske_plutonium_238"
	and both_plutonium_238.recipe.ske_plutonium_238_reform.results[1].type == "item"
	and both_plutonium_238.recipe.ske_plutonium_238_reform.results[1].name == "plutonium-238",
	"item recipe references are renamed while same-id Skewer fluid references stay unchanged")
check(both_plutonium_238.recipe["plutonium-238-recycling"]
	and both_plutonium_238.recipe["plutonium-238-recycling"].hidden ~= true
	and both_plutonium_238.recipe["ske_plutonium_238-recycling"].hidden == true
	and both_plutonium_238.recipe["ske_plutonium_238-recycling"].ingredients[1].name == "ske_plutonium_238",
	"the duplicate Skewer recycling recipe is hidden without being renamed")
check(#both_pu238_data.runtime_pairs == 1 and both_pu238_data.runtime_pairs[1].kind == "items"
	and both_pu238_data.runtime_pairs[1].from == "ske_plutonium_238"
	and both_pu238_data.runtime_pairs[1].to == "plutonium-238",
	"the item chain publishes only its item migration pair")
check(both_plutonium_238.fluid.ske_plutonium_238.name == "ske_plutonium_238",
	"the item chain leaves the same-named Skewer fluid prototype alone")

definitions.items = plutonium_238_actual.items
definitions.fluids = plutonium_238_actual.fluids
definitions.chains = plutonium_238_actual.chains
definitions.recipes = plutonium_238_actual.recipes
definitions.triggers = plutonium_238_actual.triggers
rawset(_G, "mods", {})

local isotope_actual = {
	items = definitions.items,
	fluids = definitions.fluids,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
local isotope_chains = {}
for _, chain in ipairs(definitions.chains) do
	local first = chain.members[1].name
	if first == "plutonium-239" or first == "ei-uranium-233" or first == "ei-thorium-232" then
		isotope_chains[first] = chain
	end
end
check(isotope_chains["plutonium-239"] and isotope_chains["ei-uranium-233"] and isotope_chains["ei-thorium-232"],
	"the plutonium-239, uranium-233 and thorium-232 chains are defined")

definitions.items = {}
definitions.fluids = {}
definitions.chains = {isotope_chains["plutonium-239"]}
definitions.recipes = {}
definitions.triggers = {}

local function isotope_world(cerys, esi, redux, skewer)
	local raw = {item = {}, fluid = {}, recipe = {}, technology = {}, furnace = {}}
	local function add_item(name, stack_size, weight)
		raw.item[name] = {name = name, icon = name .. ".png", icon_size = 64, stack_size = stack_size, weight = weight}
	end
	if cerys then add_item("plutonium-239", 200, 10000) end
	if esi then
		add_item("ei-plutonium-239", 100)
		add_item("ei-uranium-233", 100)
		add_item("ei-thorium-232", 100)
	end
	if redux then
		add_item("fi_plutonium239", 20, 50000)
		add_item("fi_uranium233", 20, 50000)
		add_item("fi_thorium232", 20, 50000)
	end
	if skewer then
		add_item("ske_plutonium_239", 100, 50000)
		add_item("ske_uranium_233", 100, 50000)
	end
	local installed = {}
	if cerys then installed["Cerys-Moon-of-Fulgora"] = "4.25.1" end
	if esi then installed["exotic-space-industries-razi"] = "1.1.3" end
	if redux then installed["248k-Redux"] = "2.1.53" end
	if skewer then installed.skewer_shattered_planet = "1.0.42" end
	rawset(_G, "mods", installed)
	rawset(_G, "data", {raw = raw, extend = extend})
	return raw
end

for mask = 0, 3 do
	local esi = mask % 2 == 1
	local redux = math.floor(mask / 2) % 2 == 1
	isotope_world(true, esi, redux, true)
	local active, active_chains = merges.active(definitions)
	local expected = {}
	if esi then expected[#expected + 1] = "ei-plutonium-239" end
	if redux then expected[#expected + 1] = "fi_plutonium239" end
	check(#active == #expected and #active_chains == 1
		and active_chains[1].members[1].name == "plutonium-239",
		"Cerys remains the Pu-239 owner for ESI/248k availability mask " .. mask)
	for index, from in ipairs(expected) do
		check(active[index].kind == "items" and active[index].from == from and active[index].to == "plutonium-239"
			and active[index].target_mod == "Cerys-Moon-of-Fulgora",
			"Pu-239 follows the Cerys, ESI and 248k owner order for mask " .. mask)
	end
end

definitions.chains = {isotope_chains["ei-uranium-233"], isotope_chains["ei-thorium-232"]}
for mask = 0, 3 do
	local esi = mask % 2 == 1
	local redux = math.floor(mask / 2) % 2 == 1
	isotope_world(false, esi, redux, true)
	local active, active_chains = merges.active(definitions)
	check(#active == (esi and redux and 2 or 0), "U-233 and Th-232 only merge when ESI and 248k are both present")
	if esi and redux then
		check(active[1].from == "fi_thorium232" and active[1].to == "ei-thorium-232"
			and active[2].from == "fi_uranium233" and active[2].to == "ei-uranium-233",
			"ESI owns U-233 and Th-232 when both sources are installed")
	elseif esi or redux then
		local expected = esi and "ei-uranium-233" or "fi_uranium233"
		check(active_chains[1].members[1].name == expected,
			"the sole U-233 owner is the chain fallback for availability mask " .. mask)
		local expected_thorium = esi and "ei-thorium-232" or "fi_thorium232"
		check(active_chains[2].members[1].name == expected_thorium,
			"the sole Th-232 owner is the chain fallback for availability mask " .. mask)
	else
		check(#active_chains == 0, "absent U-233 and Th-232 owners create no active chain")
	end
end

local function apply_isotope_holders(chains, cerys, esi, redux)
	definitions.chains = chains
	local raw = isotope_world(cerys, esi, redux, false)
	merges.data_final_fixes()
	return raw, raw["mod-data"]["razi-merges"].data
end

local pu239_holder_world, pu239_holder_data = apply_isotope_holders({isotope_chains["plutonium-239"]}, true, false, false)
check(pu239_holder_world.item["ei-plutonium-239"].hidden
	and pu239_holder_world.item["ei-plutonium-239"].stack_size == 100
	and pu239_holder_world.item.fi_plutonium239.hidden
	and pu239_holder_world.item.fi_plutonium239.stack_size == 20
	and #pu239_holder_data.holders == 2,
	"Cerys alone creates hidden ESI and 248k Pu-239 holders with their recorded stacks")

local u_th_esi_world, u_th_esi_data = apply_isotope_holders({
	isotope_chains["ei-uranium-233"], isotope_chains["ei-thorium-232"],
}, false, true, false)
check(u_th_esi_world.item.fi_uranium233.hidden and u_th_esi_world.item.fi_uranium233.weight == 50000
	and u_th_esi_world.item.fi_thorium232.hidden and u_th_esi_world.item.fi_thorium232.weight == 50000
	and #u_th_esi_data.holders == 2,
	"ESI alone creates hidden 248k holders for U-233 and Th-232")

local u_th_redux_world, u_th_redux_data = apply_isotope_holders({
	isotope_chains["ei-uranium-233"], isotope_chains["ei-thorium-232"],
}, false, false, true)
check(u_th_redux_world.item["ei-uranium-233"].hidden
	and u_th_redux_world.item["ei-uranium-233"].stack_size == 100
	and u_th_redux_world.item["ei-thorium-232"].hidden
	and u_th_redux_world.item["ei-thorium-232"].stack_size == 100
	and #u_th_redux_data.holders == 2,
	"248k alone creates hidden ESI holders for U-233 and Th-232")

definitions.chains = {
	isotope_chains["plutonium-239"], isotope_chains["ei-uranium-233"], isotope_chains["ei-thorium-232"],
}
definitions.recipes = {
	fi_plutonium239 = isotope_actual.recipes.fi_plutonium239,
	fi_uranium233 = isotope_actual.recipes.fi_uranium233,
	fi_thorium232 = isotope_actual.recipes.fi_thorium232,
	fi_purify_iron = isotope_actual.recipes.fi_purify_iron,
}
local recycling = function(name, input)
	return {name = name, type = "recipe", ingredients = {{type = "item", name = input}},
		results = {{type = "item", name = "stone"}}, categories = {"recycling"}}
end
local isotope_recycling_world = isotope_world(true, true, true, true)
isotope_recycling_world.furnace.recycler = {crafting_categories = {"recycling"}}
isotope_recycling_world.recipe = {
	fi_plutonium239 = {name = "fi_plutonium239", ingredients = {{type = "item", name = "spent-fuel"}},
		results = {{type = "item", name = "fi_plutonium239"}}},
	fi_uranium233 = {name = "fi_uranium233", ingredients = {{type = "item", name = "spent-thorium"}},
		results = {{type = "item", name = "fi_uranium233"}}},
	fi_thorium232 = {name = "fi_thorium232", ingredients = {{type = "item", name = "stone"}},
		results = {{type = "item", name = "fi_thorium232"}}},
	fi_purify_iron = {name = "fi_purify_iron", ingredients = {{type = "item", name = "iron-ore"}},
		results = {{type = "item", name = "fi_thorium232"}}},
	["plutonium-239-recycling"] = recycling("plutonium-239-recycling", "plutonium-239"),
	["ei-plutonium-239-recycling"] = recycling("ei-plutonium-239-recycling", "ei-plutonium-239"),
	["fi_plutonium239-recycling"] = recycling("fi_plutonium239-recycling", "fi_plutonium239"),
	["ei-uranium-233-recycling"] = recycling("ei-uranium-233-recycling", "ei-uranium-233"),
	["fi_uranium233-recycling"] = recycling("fi_uranium233-recycling", "fi_uranium233"),
	["ei-thorium-232-recycling"] = recycling("ei-thorium-232-recycling", "ei-thorium-232"),
	["fi_thorium232-recycling"] = recycling("fi_thorium232-recycling", "fi_thorium232"),
}
rawset(_G, "data", {raw = isotope_recycling_world, extend = extend})
merges.data_final_fixes()
for _, pair in ipairs({
	{"plutonium-239-recycling", "ei-plutonium-239-recycling", "fi_plutonium239-recycling"},
	{"ei-uranium-233-recycling", "fi_uranium233-recycling"},
	{"ei-thorium-232-recycling", "fi_thorium232-recycling"},
}) do
	check(isotope_recycling_world.recipe[pair[1]].hidden ~= true,
		pair[1] .. " should remain the visible isotope recycling recipe")
	for index = 2, #pair do
		check(isotope_recycling_world.recipe[pair[index]].hidden == true,
			pair[index] .. " should be hidden as a duplicate isotope recycling recipe")
	end
end

definitions.items = isotope_actual.items
definitions.fluids = isotope_actual.fluids
definitions.chains = isotope_actual.chains
definitions.recipes = isotope_actual.recipes
definitions.triggers = isotope_actual.triggers
rawset(_G, "mods", {})

print("test_merges_chains: ok")
