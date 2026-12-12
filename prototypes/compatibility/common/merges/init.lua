local definitions = require("prototypes.compatibility.common.merges.definitions")
local items = require("prototypes.compatibility.common.merges.items")
local fluids = require("prototypes.compatibility.common.merges.fluids")
local merge_audit = require("prototypes.compatibility.common.merges.audit")
local transitions = require("prototypes.compatibility.common.merges.transitions")

local merges = {}
local item_types = {
	"item", "tool", "capsule", "module", "ammo", "item-with-entity-data", "rail-planner", "repair-tool", "gun",
	"armor", "selection-tool",
}

local function find_item(name)
	for _, kind in ipairs(item_types) do
		local prototype = data.raw[kind] and data.raw[kind][name]
		if prototype then
			return prototype
		end
	end
	return nil
end

local function visible(prototype)
	return prototype ~= nil and prototype.hidden ~= true
end

local function find_endpoint(kind, name)
	if kind == "fluids" then
		return (data.raw.fluid or {})[name]
	end
	return find_item(name)
end

local function pair_lists(source)
	return {
		{kind = "items", pairs = source.items or {}},
		{kind = "fluids", pairs = source.fluids or {}},
	}
end

function merges.active(source)
	local active = {}
	local active_chains = {}
	for _, list in ipairs(pair_lists(source)) do
		for _, pair in ipairs(list.pairs) do
			local from = find_endpoint(list.kind, pair.from)
			local to = find_endpoint(list.kind, pair.to)
			if visible(from) and visible(to) then
				local active_pair = {}
				for key, value in pairs(pair) do
					active_pair[key] = value
				end
				active_pair.kind = list.kind
				active[#active + 1] = active_pair
			end
		end
	end
	for _, chain in ipairs(source.chains or {}) do
		local members = {}
		for _, member in ipairs(chain.members) do
			if visible(find_endpoint(chain.kind, member.name)) then
				members[#members + 1] = member
			end
		end
		if #members > 1 then
			local names = {}
			for _, member in ipairs(members) do
				names[#names + 1] = member.name
			end
			local chain_signature = table.concat(names, ">")
			active_chains[#active_chains + 1] = {definition = chain, members = members, signature = chain_signature}
			local winner = members[1]
			if winner then
				for index = 2, #members do
					active[#active + 1] = {
						from = members[index].name,
						to = winner.name,
						kind = chain.kind,
						stack = chain.stack,
						runtime = true,
						target_mod = winner.mod,
						chain = chain_signature,
					}
				end
			end
		elseif #members == 1 then
			active_chains[#active_chains + 1] = {definition = chain, members = members, signature = members[1].name}
		end
	end

	local active_from = {}
	for _, pair in ipairs(active) do
		active_from[pair.kind .. "\0" .. pair.from] = true
	end
	for _, pair in ipairs(active) do
		if pair.to == pair.from then
			error("Invalid active merge pair " .. pair.from .. " -> " .. pair.to .. ": target matches its source")
		end
		if active_from[pair.kind .. "\0" .. pair.to] then
			error("Invalid active merge pair " .. pair.from .. " -> " .. pair.to
				.. ": target is the source of another active pair")
		end
	end

	table.sort(active, function(a, b)
		if a.kind ~= b.kind then
			return a.kind < b.kind
		end
		if a.from ~= b.from then
			return a.from < b.from
		end
		return a.to < b.to
	end)
	return active, active_chains
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, nested in pairs(value) do
		result[key] = copy(nested)
	end
	return result
end

local function sorted_names(source)
	local names = {}
	for name in pairs(source) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

local function holder_prototype(member, winner, winner_name)
	local prototype = {
		type = member.holder.type or "item",
		name = member.name,
		hidden = true,
		hidden_in_factoriopedia = true,
		localised_name = copy(winner.localised_name or {"item-name." .. winner_name}),
		subgroup = winner.subgroup,
		order = winner.order,
	}
	if type(winner.icons) == "table" then
		prototype.icons = copy(winner.icons)
	else
		prototype.icon = winner.icon
		prototype.icon_size = winner.icon_size
		prototype.icon_mipmaps = winner.icon_mipmaps
	end
	for key, value in pairs(member.holder) do
		prototype[key] = copy(value)
	end
	if prototype.type == "capsule" then
		prototype.capsule_action = copy(winner.capsule_action)
	end
	return prototype
end

local function fluid_holder_prototype(member, winner, winner_name)
	local prototype = {
		type = "fluid",
		name = member.name,
		hidden = true,
		hidden_in_factoriopedia = true,
		default_temperature = winner.default_temperature,
		base_color = copy(winner.base_color),
		flow_color = copy(winner.flow_color),
	}
	for key, value in pairs(member.holder) do
		prototype[key] = copy(value)
	end
	prototype.type = "fluid"
	prototype.name = member.name
	prototype.hidden = true
	prototype.hidden_in_factoriopedia = true
	prototype.base_color = copy(winner.base_color)
	prototype.flow_color = copy(winner.flow_color)
	prototype.localised_name = copy(winner.localised_name or {"fluid-name." .. winner_name})
	prototype.subgroup = winner.subgroup
	prototype.order = winner.order
	if type(winner.icons) == "table" then
		prototype.icons = copy(winner.icons)
	else
		prototype.icon = winner.icon
		prototype.icon_size = winner.icon_size
	end
	return prototype
end

local function create_holders(chains)
	local prototypes_to_add, runtime_pairs, holders = {}, {}, {}
	for _, chain in ipairs(chains) do
		local kind = chain.definition.kind
		if kind == "items" or kind == "fluids" then
			local winner_member = chain.members[1]
			local winner = find_endpoint(kind, winner_member.name)
			if winner then
				for _, member in ipairs(chain.definition.members) do
					if not find_endpoint(kind, member.name) and type(member.holder) == "table" then
						local prototype = kind == "fluids"
							and fluid_holder_prototype(member, winner, winner_member.name)
							or holder_prototype(member, winner, winner_member.name)
						prototypes_to_add[#prototypes_to_add + 1] = prototype
						runtime_pairs[#runtime_pairs + 1] = {
							from = member.name,
							to = winner_member.name,
							kind = chain.definition.kind,
							chain = chain.signature,
							holder = true,
						}
						holders[#holders + 1] = member.name
						log("razi-protocol: holder " .. member.name .. " for " .. winner_member.name)
					end
				end
				if kind == "fluids" then
					for index = 2, #chain.members do
						local from = chain.members[index].name .. "-barrel"
						local to = winner_member.name .. "-barrel"
						if data.raw.item and data.raw.item[from] and data.raw.item[to] then
							runtime_pairs[#runtime_pairs + 1] = {
								from = from,
								to = to,
								kind = "items",
								chain = chain.signature,
							}
							log("razi-protocol: barrel merge " .. from .. " -> " .. to)
						end
					end
				end
			end
		end
	end
	if #prototypes_to_add > 0 then
		data:extend(prototypes_to_add)
	end
	table.sort(runtime_pairs, function(left, right)
		return left.from < right.from
	end)
	table.sort(holders)
	return runtime_pairs, holders
end

local function add_hidden_holmium_pair(chains, runtime_pairs)
	for _, chain in ipairs(chains) do
		if chain.definition.kind == "items" and #chain.members == 1 and #chain.definition.members == 2 then
			local participants = {}
			for _, member in ipairs(chain.definition.members) do
				participants[member.name] = member
			end
			if participants["foliax-holmium-powder"] and participants["holmium-powder"] then
				local winner = chain.members[1]
				for name in pairs(participants) do
					if name ~= winner.name then
						local hidden = find_endpoint("items", name)
						if hidden and hidden.hidden == true then
							local changed_recipes = 0
							for _, recipe in pairs(data.raw.recipe or {}) do
								if recipe.hidden ~= true then
									local changed = false
									for _, result in pairs(recipe.results or {}) do
										if type(result) == "table" and (result.type or "item") == "item"
											and result.name == name then
											result.name = winner.name
											changed = true
										end
									end
									if recipe.main_product == name then
										recipe.main_product = winner.name
										changed = true
									end
									if changed then
										changed_recipes = changed_recipes + 1
									end
								end
							end
							runtime_pairs[#runtime_pairs + 1] = {
								from = name,
								to = winner.name,
								kind = "items",
								chain = chain.signature,
							}
							log("razi-protocol: hidden Holmium powder " .. name .. " -> " .. winner.name
								.. "; updated " .. changed_recipes .. " recipe outputs")
						end
						break
					end
				end
			end
		end
	end
end

local function remove_unlocks(names)
	local removed = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and effect.type == "unlock-recipe" and names[effect.recipe] then
				table.remove(effects, index)
				removed = removed + 1
			end
		end
	end
	return removed
end

local function remove_recipe_links(names)
	local removed_effects = 0
	local fixed_recipes = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and names[effect.recipe]
				and (effect.type == "unlock-recipe" or effect.type == "change-recipe-productivity") then
				table.remove(effects, index)
				removed_effects = removed_effects + 1
			end
		end
	end
	for kind, prototypes in pairs(data.raw) do
		if kind ~= "recipe" then
			for _, prototype in pairs(prototypes) do
				if type(prototype) == "table" and names[prototype.fixed_recipe] then
					prototype.fixed_recipe = nil
					fixed_recipes = fixed_recipes + 1
				end
			end
		end
	end
	return removed_effects, fixed_recipes
end

local function apply_actions(actions)
	local recipes = data.raw.recipe or {}
	for _, name in ipairs(sorted_names(actions)) do
		local action = actions[name]
		local recipe = recipes[name]
		if recipe then
			if action.kind == "set" then
				recipe.ingredients = copy(action.value.ingredients)
				recipe.results = copy(action.value.results)
				log("razi-protocol: set recipe " .. name)
			elseif action.kind == "replace" then
				recipe.enabled = false
				recipe.hidden = true
				recipe.hidden_in_factoriopedia = true
				local unlocks = remove_unlocks({[name] = true})
				local generated = action.generated and action.generated .. " " or ""
				log("razi-protocol: replaced " .. generated .. "recipe " .. name .. " with " .. action.target .. "; removed "
					.. unlocks .. " unlocks")
			elseif action.kind == "remove" then
				recipes[name] = nil
				local effects, fixed = remove_recipe_links({[name] = true})
				local label = action.generated and (action.generated .. " duplicate ") or ""
				log("razi-protocol: removed " .. label .. "recipe " .. name .. "; removed " .. effects .. " effects and "
					.. fixed .. " fixed recipes")
			end
		end
	end
end

local function apply_pair_options(active)
	for _, pair in ipairs(active) do
		if pair.kind == "items" and pair.stack == "max" then
			local from = find_item(pair.from)
			local to = find_item(pair.to)
			if from and to and type(from.stack_size) == "number" and type(to.stack_size) == "number" then
				local maximum = math.max(from.stack_size, to.stack_size)
				if to.stack_size ~= maximum then
					to.stack_size = maximum
					log("razi-protocol: stack size for " .. pair.to .. " is " .. maximum .. " (max of " .. pair.from .. " and "
						.. pair.to .. ")")
				end
			end
		end
		if pair.unlocks then
			local added = 0
			for _, technology_name in ipairs(sorted_names(pair.unlocks)) do
				local technology = data.raw.technology and data.raw.technology[technology_name]
				if technology then
					technology.effects = technology.effects or {}
					local existing = {}
					for _, effect in pairs(technology.effects) do
						if effect.type == "unlock-recipe" then
							existing[effect.recipe] = true
						end
					end
					for _, recipe_name in ipairs(pair.unlocks[technology_name]) do
						if not existing[recipe_name] then
							technology.effects[#technology.effects + 1] = {type = "unlock-recipe", recipe = recipe_name}
							existing[recipe_name] = true
							added = added + 1
						end
					end
				end
			end
			if added > 0 then
				log("razi-protocol: added " .. added .. " recipe unlocks for " .. pair.from .. " -> " .. pair.to)
			end
		end
	end
end

function merges.audit(active, source)
	return merge_audit.audit(active, source or definitions)
end

function merges.data_final_fixes()
	local active, active_chains = merges.active(definitions)
	local context = merge_audit.prepare(active, definitions)
	local actions = merge_audit.build_action_plan(active, definitions, context)
	for _, message in ipairs(merge_audit.audit(active, definitions, context)) do
		log("razi-protocol: warning: merge " .. message)
	end

	local runtime_pairs = {}
	local active_items, active_fluids = {}, {}
	for _, pair in ipairs(active) do
		if pair.runtime then
			runtime_pairs[#runtime_pairs + 1] = {
				from = pair.from,
				to = pair.to,
				kind = pair.kind,
				chain = pair.chain,
			}
		end
		if pair.kind == "items" then
			active_items[#active_items + 1] = pair
		else
			active_fluids[#active_fluids + 1] = pair
		end
	end
	fluids.data_final_fixes(active_fluids, context.skip_rename)
	items.data_final_fixes(active_items, context.skip_rename, context.protected)
	apply_actions(actions)
	apply_pair_options(active)
	local holder_pairs, holders = create_holders(active_chains)
	for _, pair in ipairs(holder_pairs) do
		runtime_pairs[#runtime_pairs + 1] = pair
	end
	add_hidden_holmium_pair(active_chains, runtime_pairs)
	table.sort(runtime_pairs, function(a, b)
		if a.kind ~= b.kind then
			return a.kind < b.kind
		end
		return a.from < b.from
	end)
	transitions.data_final_fixes(active)
	data:extend({{type = "mod-data", name = "razi-merges", data = {runtime_pairs = runtime_pairs, holders = holders}}})
end

return merges
