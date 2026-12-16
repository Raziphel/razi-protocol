-- ESI owns the shared acid, cold coolant, and tritium fluid chains.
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

local expected = {
	{
		from = "fi_strong_acid", to = "ei-hydrofluoric-acid",
		holders = {
			["ei-hydrofluoric-acid"] = {default_temperature = 15, max_temperature = 1000, gas_temperature = 100},
			fi_strong_acid = {default_temperature = 15, max_temperature = 1500, heat_capacity = "100kJ"},
		},
	},
	{
		from = "fu_lead_fluid_cold", to = "ei-cold-coolant",
		holders = {
			["ei-cold-coolant"] = {default_temperature = 15, max_temperature = 1000, gas_temperature = 100},
			fu_lead_fluid_cold = {default_temperature = 15, max_temperature = 1500, heat_capacity = "100kJ"},
		},
	},
	{
		from = "fu_tritium", to = "ei-tritium",
		holders = {
			["ei-tritium"] = {default_temperature = 15, max_temperature = 1000, gas_temperature = 15},
			fu_tritium = {default_temperature = 15, max_temperature = 1000, heat_capacity = "1kJ"},
		},
	},
}

local function chain_for(pair)
	for _, chain in ipairs(definitions.chains) do
		if chain.kind == "fluids" and chain.members[1].name == pair.to then
			return chain
		end
	end
	return nil
end

for _, pair in ipairs(expected) do
	local chain = chain_for(pair)
	assert(chain and #chain.members == 2, pair.to .. " should have a two-fluid owner chain")
	check(chain.members[1].name == pair.to and chain.members[1].mod == "exotic-space-industries-razi"
		and chain.members[2].name == pair.from and chain.members[2].mod == "248k-Redux",
		pair.to .. " should win over " .. pair.from)
	for name, fields in pairs(pair.holders) do
		local member
		for _, candidate in ipairs(chain.members) do
			if candidate.name == name then member = candidate end
		end
		if not member then
			error(name .. " should define a fluid holder")
		end
	assert(type(member.holder) == "table", name .. " should define a fluid holder")
		for field, value in pairs(fields) do
			check(member.holder[field] == value, name .. " should preserve " .. field)
		end
	end

	for mask = 0, 3 do
		local has_esi = mask % 2 == 1
		local has_248k = math.floor(mask / 2) % 2 == 1
		local fluids = {}
		if has_esi then fluids[pair.to] = {name = pair.to} end
		if has_248k then fluids[pair.from] = {name = pair.from} end
		rawset(_G, "data", {raw = {fluid = fluids}})
		local active, active_chains = merges.active({items = {}, fluids = {}, chains = {chain}})
		if has_esi and has_248k then
			check(#active == 1 and active[1].from == pair.from and active[1].to == pair.to
				and active[1].kind == "fluids" and active[1].chain == pair.to .. ">" .. pair.from,
				pair.to .. " should win when both fluids are present")
		elseif has_esi or has_248k then
			local expected_winner = has_esi and pair.to or pair.from
			check(#active == 0 and active_chains[1].members[1].name == expected_winner,
				"the only installed " .. pair.to .. " owner should remain the chain winner")
		else
			check(#active == 0 and #active_chains == 0, "a chain without either fluid should be inactive")
		end
	end
end

local original = {
	items = definitions.items,
	fluids = definitions.fluids,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
local definitions_for_test = definitions --[[@as any]]

local acid_chain = chain_for(expected[1])
assert(acid_chain, "acid chain should exist for the barrel test")
definitions_for_test.items = {}
definitions_for_test.fluids = {}
definitions_for_test.chains = {acid_chain}
definitions_for_test.recipes = {}
definitions_for_test.triggers = {}

local function extend(_, prototypes)
	for _, prototype in ipairs(prototypes) do
		data.raw[prototype.type] = data.raw[prototype.type] or {}
		data.raw[prototype.type][prototype.name] = prototype
	end
end

---@return table[]
local function barrel_pairs(has_target_barrel)
	local items = { [expected[1].from .. "-barrel"] = {name = expected[1].from .. "-barrel"} }
	if has_target_barrel then
		items[expected[1].to .. "-barrel"] = {name = expected[1].to .. "-barrel"}
	end
	local fluid_prototypes = {
		[expected[1].from] = {name = expected[1].from, icon = "old.png", icon_size = 64,
			default_temperature = 15, max_temperature = 1500, base_color = {}, flow_color = {}},
		[expected[1].to] = {name = expected[1].to, icon = "new.png", icon_size = 64,
			default_temperature = 15, max_temperature = 1000, base_color = {}, flow_color = {}},
	}
	rawset(_G, "data", {raw = {item = items, fluid = fluid_prototypes, recipe = {}, technology = {}, furnace = {}},
		extend = extend})
	merges.data_final_fixes()
	return data.raw["mod-data"]["razi-merges"].data.runtime_pairs --[[@as table[] ]]
end

local both_barrels = barrel_pairs(true)
local barrel_pair
for _, pair in ipairs(both_barrels) do
	if pair.from == expected[1].from .. "-barrel" then barrel_pair = pair end
end
check(barrel_pair and barrel_pair.kind == "items" and barrel_pair.to == expected[1].to .. "-barrel"
	and barrel_pair.chain == expected[1].to .. ">" .. expected[1].from,
	"both fluid barrels should add an item runtime pair with the fluid chain signature")

local one_barrel = barrel_pairs(false)
for _, pair in ipairs(one_barrel) do
	check(pair.from ~= expected[1].from .. "-barrel", "a missing target barrel should omit the barrel migration")
end

local holder_chain = {{kind = "fluids", members = {
	{name = "holder-winner", mod = "owner-a"},
	{name = "holder-fluid", mod = "owner-b", holder = {
		max_temperature = 1400, heat_capacity = "100kJ", gas_temperature = 80,
	}},
}}}
definitions_for_test.chains = holder_chain
rawset(_G, "data", {raw = {
	item = {}, fluid = { ["holder-winner"] = {
		name = "holder-winner", icon = "winner.png", icon_size = 64,
		icons = {{icon = "winner-layer.png", icon_size = 64}},
		default_temperature = 20, max_temperature = 1200, heat_capacity = "1kJ",
		base_color = {r = 0.1, g = 0.2, b = 0.3}, flow_color = {r = 0.4, g = 0.5, b = 0.6},
		localised_name = {"fluid-name.holder-winner"}, subgroup = "fluid-group", order = "a[winner]",
	}}, recipe = {}, technology = {}, furnace = {},
}, extend = extend})
merges.data_final_fixes()
local holder = data.raw.fluid["holder-fluid"]
assert(holder and holder.icons and holder.localised_name, "fluid holder should have identity fields")
check(holder.type == "fluid" and holder.name == "holder-fluid" and holder.hidden
	and holder.hidden_in_factoriopedia, "a missing chain member should get a hidden fluid holder")
check(holder.default_temperature == 20 and holder.max_temperature == 1400 and holder.heat_capacity == "100kJ"
	and holder.gas_temperature == 80, "the holder should use member properties and winner defaults for required fields")
check(holder.icons[1].icon == "winner-layer.png" and holder.base_color.r == 0.1 and holder.flow_color.r == 0.4
	and holder.localised_name[1] == "fluid-name.holder-winner" and holder.subgroup == "fluid-group"
	and holder.order == "a[winner]", "a fluid holder should take its identity and colors from the winner")
local active = merges.active({items = {}, fluids = {}, chains = holder_chain})
check(#active == 0, "a generated fluid holder should stay outside active recipe merges")
local holder_data = data.raw["mod-data"]["razi-merges"].data
check(holder_data.holders[1] == "holder-fluid" and holder_data.runtime_pairs[1].holder == true
	and holder_data.runtime_pairs[1].kind == "fluids" and holder_data.runtime_pairs[1].from == "holder-fluid"
	and holder_data.runtime_pairs[1].to == "holder-winner",
	"a fluid holder should be published as a holder runtime pair")

definitions_for_test.items = original.items
definitions_for_test.fluids = original.fluids
definitions_for_test.chains = original.chains
definitions_for_test.recipes = original.recipes
definitions_for_test.triggers = original.triggers

print("test_merges_fluid_chains: ok")
