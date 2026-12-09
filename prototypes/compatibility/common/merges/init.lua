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
	for _, list in ipairs(pair_lists(source)) do
		for _, pair in ipairs(list.pairs) do
			local from = find_endpoint(list.kind, pair.from)
			local to_name, target_mod = pair.to, pair.target_mod
			if visible(from) and pair.targets then
				to_name, target_mod = nil, nil
				for _, target in ipairs(pair.targets) do
					if visible(find_endpoint(list.kind, target.to)) then
						to_name, target_mod = target.to, target.mod
						break
					end
				end
			end
			local to = to_name and find_endpoint(list.kind, to_name)
			if visible(from) and visible(to) then
				local active_pair = {}
				for key, value in pairs(pair) do
					active_pair[key] = value
				end
				active_pair.to = to_name
				active_pair.target_mod = target_mod
				active_pair.kind = list.kind
				active[#active + 1] = active_pair
			end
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
	return active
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
	local active = merges.active(definitions)
	local context = merge_audit.prepare(active, definitions)
	local actions = merge_audit.build_action_plan(active, definitions, context)
	for _, message in ipairs(merge_audit.audit(active, definitions, context)) do
		log("razi-protocol: warning: merge " .. message)
	end

	local runtime_pairs = {}
	local active_items, active_fluids = {}, {}
	for _, pair in ipairs(active) do
		if pair.runtime then
			runtime_pairs[#runtime_pairs + 1] = {from = pair.from, to = pair.to}
		end
		if pair.kind == "items" then
			active_items[#active_items + 1] = pair
		else
			active_fluids[#active_fluids + 1] = pair
		end
	end
	table.sort(runtime_pairs, function(a, b)
		if a.from ~= b.from then
			return a.from < b.from
		end
		return a.to < b.to
	end)
	data:extend({{type = "mod-data", name = "razi-merges", data = {runtime_pairs = runtime_pairs}}})

	fluids.data_final_fixes(active_fluids, context.skip_rename)
	items.data_final_fixes(active_items, context.skip_rename, context.protected)
	apply_actions(actions)
	apply_pair_options(active)
	transitions.data_final_fixes(active)
end

return merges
