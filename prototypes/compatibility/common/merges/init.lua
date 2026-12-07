local definitions = require("prototypes.compatibility.common.merges.definitions")
local items = require("prototypes.compatibility.common.merges.items")
local fluids = require("prototypes.compatibility.common.merges.fluids")

local merges = {}
local item_types = {
	"item", "tool", "capsule", "module", "ammo", "item-with-entity-data", "rail-planner", "repair-tool", "gun",
	"armor", "selection-tool",
}
local service_recipe_patterns = {"%s-flaring", "%s-outlet", "maraxsis-fluid-void-%s", "kr-burn-%s"}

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
			local from, to
			if list.kind == "fluids" then
				local prototypes = data.raw.fluid or {}
				from = prototypes[pair.from]
				to = prototypes[pair.to]
			else
				from = find_item(pair.from)
				to = find_item(pair.to)
			end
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

local function deep_equal(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not deep_equal(value, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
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

local function decision_value(record, active)
	if type(record) == "table" and record.when_mod then
		if not (mods and mods[record.when_mod]) then
			return nil, false
		end
	end
	if type(record) == "table" and record.when_from then
		local active_from = false
		for _, pair in ipairs(active or {}) do
			if pair.from == record.when_from then
				active_from = true
				break
			end
		end
		if not active_from then
			return nil, false
		end
	end
	if type(record) == "table" and (record.when_mod or record.when_from) then
		return record.decision, true
	end
	return record, true
end

local function entries(recipe, key)
	local list = recipe[key]
	if type(list) == "table" then
		return list
	end
	if key == "results" and recipe.result then
		return {{type = "item", name = recipe.result, amount = recipe.result_count or 1}}
	end
	return {}
end

local function recipe_mentions(recipe, pair)
	local item_type = pair.kind == "fluids" and "fluid" or "item"
	local reads, makes = false, false
	for _, ingredient in pairs(entries(recipe, "ingredients")) do
		if type(ingredient) == "table" and (ingredient.type or "item") == item_type and ingredient.name == pair.from then
			reads = true
		end
	end
	for _, result in pairs(entries(recipe, "results")) do
		if type(result) == "table" and (result.type or "item") == item_type and result.name == pair.from then
			makes = true
		end
	end
	return reads, makes
end

local function recipe_touches_active(recipe, active)
	for _, pair in ipairs(active) do
		local reads, makes = recipe_mentions(recipe, pair)
		if reads or makes then
			return true
		end
	end
	return false
end

local function set_matches(recipe, set)
	return type(set) == "table" and type(set.from) == "table"
		and deep_equal(recipe.ingredients, set.from.ingredients)
		and deep_equal(recipe.results, set.from.results)
end

local function item_renames(active)
	local renamed = {}
	for _, pair in ipairs(active) do
		if pair.kind == "items" then
			renamed[pair.from] = pair.to
		end
	end
	return renamed
end

local function references_barrel(recipe, fluid)
	for _, barrel in ipairs({fluid .. "-barrel", fluid .. "-titanium-barrel"}) do
		for _, key in ipairs({"ingredients", "results"}) do
			for _, entry in pairs(entries(recipe, key)) do
				if type(entry) == "table" and (entry.type or "item") == "item" and entry.name == barrel then
					return true
				end
			end
		end
	end
	return false
end

local function generator_recipe(name, recipe, active)
	if name:sub(1, #"usnr_aperture_control_") == "usnr_aperture_control_" then
		return true
	end
	for _, pair in ipairs(active) do
		if pair.kind == "items" and name == "umr_interface_" .. pair.from .. "_recipe" then
			return true
		end
		if pair.kind == "fluids" then
			for _, pattern in ipairs(service_recipe_patterns) do
				if name == string.format(pattern, pair.from) then
					return true
				end
			end
			if references_barrel(recipe, pair.from) then
				return true
			end
		end
	end
	return false
end

local function sorted_names(source)
	local names = {}
	for name in pairs(source or {}) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

local function warning(warnings, pair, reason)
	warnings[#warnings + 1] = pair.from .. " -> " .. pair.to .. ": " .. reason
end

local function warning_pair(active, recipe, set)
	if set and type(set.from) == "table" then
		for _, pair in ipairs(active) do
			for _, entry in pairs(set.from.ingredients or {}) do
				if entry.name == pair.from then
					return pair
				end
			end
			for _, entry in pairs(set.from.results or {}) do
				if entry.name == pair.from then
					return pair
				end
			end
		end
	end
	for _, pair in ipairs(active) do
		if recipe and recipe_touches_active(recipe, {pair}) then
			return pair
		end
	end
	return active[1]
end

local function trigger_item(trigger)
	local item = trigger.item
	if type(item) == "table" then
		return item.name
	end
	return item
end

local function trigger_matches(trigger, pair, name)
	if not trigger then
		return false
	end
	if pair.kind == "fluids" then
		return trigger.type == "craft-fluid" and trigger.fluid == name
	end
	return (trigger.type == "craft-item" or trigger.type == "send-item-to-orbit") and trigger_item(trigger) == name
end

local function makes_from_with_keep_or_set(active, decisions)
	for name, record in pairs(decisions or {}) do
		local decision, enabled = decision_value(record, active)
		local recipe = data.raw.recipe and data.raw.recipe[name]
		local accepted = decision == "keep" or type(decision) == "table" and decision.set
			and set_matches(recipe or {}, decision.set)
		if enabled and recipe and not recipe.hidden and accepted then
			for _, pair in ipairs(active) do
				local _, makes = recipe_mentions(recipe, pair)
				if makes then
					return pair
				end
			end
		end
	end
	return nil
end

function merges.audit(active, source)
	local warnings = {}
	local recipes = source.recipes or {}
	local raw_recipes = data.raw.recipe or {}
	local skipped = items.duplicate_furnace_recipes(item_renames(active))

	for name, recipe in pairs(raw_recipes) do
		local record = recipes[name]
		local decision, enabled = decision_value(record, active)
		if not recipe.hidden and not skipped[name] and not generator_recipe(name, recipe, active)
			and not (record ~= nil and not enabled) then
			for _, pair in ipairs(active) do
				local reads, makes = recipe_mentions(recipe, pair)
				if reads or makes then
					if decision == nil then
						local action = reads and makes and "reads and makes" or (reads and "reads" or "makes")
						warning(warnings, pair, "recipe " .. name .. " " .. action .. " " .. pair.from)
					end
				end
			end
		end
	end

	for _, name in ipairs(sorted_names(recipes)) do
		local record = recipes[name]
		local decision, enabled = decision_value(record, active)
		if enabled then
			local recipe = raw_recipes[name]
			if not recipe then
				local pair = warning_pair(active, nil, type(decision) == "table" and decision.set)
				if pair then
					warning(warnings, pair, "recipe " .. name .. " has a decision but does not exist")
				end
			elseif not recipe_touches_active(recipe, active) then
				local pair = warning_pair(active, recipe, type(decision) == "table" and decision.set)
				if pair then
					warning(warnings, pair, "recipe " .. name .. " has a decision but does not touch an active from")
				end
			elseif type(decision) == "table" and decision.set and not set_matches(recipe, decision.set) then
				local pair = warning_pair(active, recipe, decision.set)
				if pair then
					warning(warnings, pair, "recipe " .. name .. " set.from does not match")
				end
			elseif decision ~= "keep" and decision ~= "remove" and not (type(decision) == "table"
				and (decision.replace or decision.set)) then
				local pair = warning_pair(active, recipe)
				if pair then
					warning(warnings, pair, "recipe " .. name .. " has an unknown decision")
				end
			end
		end
	end

	for technology_name, technology in pairs(data.raw.technology or {}) do
		local trigger = technology.research_trigger
		if trigger then
			for _, pair in ipairs(active) do
				local decision, enabled = decision_value((source.triggers or {})[technology_name], active)
				if enabled and trigger_matches(trigger, pair, pair.from) and decision ~= "rename" then
					warning(warnings, pair, "technology " .. technology_name .. " has a research_trigger on " .. pair.from
						.. " without rename")
				end
				if enabled and trigger_matches(trigger, pair, pair.to) then
					local makes_pair = makes_from_with_keep_or_set({pair}, recipes)
					if makes_pair and decision ~= "confirm" then
						warning(warnings, pair, "technology " .. technology_name .. " has a research_trigger on " .. pair.to
							.. " without confirm")
					end
				end
			end
		end
	end

	table.sort(warnings)
	return warnings
end

local function build_action_plan(active, source)
	local actions = {}
	local recipes = data.raw.recipe or {}
	for name, record in pairs(source.recipes or {}) do
		local decision, enabled = decision_value(record, active)
		local recipe = recipes[name]
		if enabled and decision and recipe and recipe_touches_active(recipe, active) then
			if decision == "remove" then
				actions[name] = {kind = "remove"}
			elseif type(decision) == "table" and decision.replace then
				actions[name] = {kind = "replace", target = decision.replace}
			elseif type(decision) == "table" and decision.set and set_matches(recipe, decision.set) then
				actions[name] = {kind = "set", value = decision.set.to}
			end
		end
	end
	for _, pair in ipairs(active) do
		if pair.kind == "items" then
			local old = "umr_interface_" .. pair.from .. "_recipe"
			local kept = "umr_interface_" .. pair.to .. "_recipe"
			if recipes[old] and recipes[kept] then
				actions[old] = {kind = "remove", generated = "UMR"}
			end
		end
	end
	return actions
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
				log("razi-protocol: replaced recipe " .. name .. " with " .. action.target .. "; removed " .. unlocks
					.. " unlocks")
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

function merges.data_final_fixes()
	local active = merges.active(definitions)
	local actions = build_action_plan(active, definitions)
	for _, message in ipairs(merges.audit(active, definitions)) do
		log("razi-protocol: warning: merge " .. message)
	end

	local active_items, active_fluids = {}, {}
	for _, pair in ipairs(active) do
		if pair.kind == "items" then
			active_items[#active_items + 1] = pair
		else
			active_fluids[#active_fluids + 1] = pair
		end
	end
	fluids.data_final_fixes(active_fluids)
	items.data_final_fixes(active_items)
	apply_actions(actions)
	apply_pair_options(active)
end

return merges
