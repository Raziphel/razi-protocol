local items = require("prototypes.compatibility.common.merges.items")

local audit = {}
local service_recipe_patterns = {"%s-flaring", "%s-outlet", "maraxsis-fluid-void-%s", "kr-burn-%s"}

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

local function decision_value(record, active)
	if type(record) == "table" and record.by_to ~= nil then
		if record.decision ~= nil then
			error("merge recipe decision cannot define both by_to and decision")
		end
		if type(record.by_to) ~= "table" or not record.when_from then
			error("merge recipe by_to requires a table and when_from")
		end
	end
	if type(record) == "table" and record.when_mod and not (mods and mods[record.when_mod]) then
		return nil, false
	end
	local when_pair
	if type(record) == "table" and record.when_from then
		local when_kind = record.when_kind or "items"
		for _, pair in ipairs(active or {}) do
			if pair.from == record.when_from and (pair.kind or "items") == when_kind then
				when_pair = pair
				break
			end
		end
		if not when_pair then
			return nil, false
		end
	end
	if type(record) == "table" and record.by_to then
		if not when_pair then
			return nil, false
		end
		return record.by_to[when_pair.to], true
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

local function set_matches(recipe, set)
	return type(set) == "table" and type(set.from) == "table"
		and deep_equal(recipe.ingredients, set.from.ingredients)
		and deep_equal(recipe.results, set.from.results)
end

local function rename_maps(active)
	local maps = {items = {}, fluids = {}}
	for _, pair in ipairs(active) do
		if pair.kind == "items" then
			maps.items[pair.from] = pair.to
		else
			maps.fluids[pair.from] = pair.to
		end
	end
	return maps
end

local function composition_issues(list, maps, label, report_active_from)
	local issues, seen_issues, names = {}, {}, {}
	for _, entry in pairs(list or {}) do
		if type(entry) == "table" and type(entry.name) == "string" then
			local entry_type = entry.type or "item"
			local renamed = (entry_type == "fluid" and maps.fluids or maps.items)[entry.name]
			if report_active_from and renamed then
				local issue = "set.to references active from " .. entry.name
				if not seen_issues[issue] then
					issues[#issues + 1] = issue
					seen_issues[issue] = true
				end
			end
			local result = renamed or entry.name
			local key = entry_type .. "\0" .. result
			local previous = names[key]
			if previous and previous ~= entry.name then
				local issue = label .. " collide after renaming: " .. previous .. " and " .. entry.name .. " become " .. result
				if not seen_issues[issue] then
					issues[#issues + 1] = issue
					seen_issues[issue] = true
				end
			else
				names[key] = entry.name
			end
		end
	end
	return issues
end

local function set_issues(set, maps)
	local issues = {}
	for _, key in ipairs({"ingredients", "results"}) do
		if type(set.to) ~= "table" then
			issues[#issues + 1] = "set.to is missing"
		else
			for _, issue in ipairs(composition_issues(entries(set.to, key), maps, "set.to " .. key, true)) do
				issues[#issues + 1] = issue
			end
		end
	end
	return issues
end

local function has_set(decision)
	return type(decision) == "table" and decision.set ~= nil
end

function audit.prepare(active, source)
	local context = {
		decisions = {},
		protected = {},
		set_results = {},
		skip_rename = {},
	}
	local recipes = source.recipes or {}
	local raw_recipes = data.raw.recipe or {}
	local maps = rename_maps(active)
	for name, record in pairs(recipes) do
		local decision, enabled = decision_value(record, active)
		context.decisions[name] = {value = decision, enabled = enabled}
		if enabled and (decision == "keep" or has_set(decision)) then
			context.protected[name] = true
		end
		local recipe = raw_recipes[name]
		if enabled and has_set(decision) and recipe and set_matches(recipe, decision.set) then
			local issues = set_issues(decision.set, maps)
			if #issues > 0 then
				context.set_results[name] = {valid = false, reason = table.concat(issues, "; ")}
				context.skip_rename[name] = true
			end
		end
	end
	for _, pair in ipairs(active) do
		if pair.kind == "items" and pair.runtime then
			local name = "umr_interface_" .. pair.from .. "_recipe"
			if raw_recipes[name] then
				context.skip_rename[name] = true
			end
		end
	end
	return context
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

local function makes_from_with_keep_or_set(context, pair)
	for name, resolved in pairs(context.decisions) do
		local decision = resolved.value
		local recipe = data.raw.recipe and data.raw.recipe[name]
		local accepted = resolved.enabled and (decision == "keep" or has_set(decision))
		if accepted and recipe and not recipe.hidden then
			local _, makes = recipe_mentions(recipe, pair)
			if makes then
				return pair
			end
		end
	end
	return nil
end

function audit.audit(active, source, context)
	context = context or audit.prepare(active, source)
	local warnings = {}
	local recipes = source.recipes or {}
	local raw_recipes = data.raw.recipe or {}
	local item_renames = {}
	for _, pair in ipairs(active) do
		if pair.kind == "items" then
			item_renames[pair.from] = pair.to
		end
	end
	local furnace_duplicates = items.duplicate_furnace_recipes(item_renames, context.protected, context.skip_rename)

	for name, recipe in pairs(raw_recipes) do
		local record = recipes[name]
		local resolved = context.decisions[name]
		local decision = resolved and resolved.value
		local missing_mod = type(record) == "table" and record.when_mod and not (mods and mods[record.when_mod])
		if not recipe.hidden and not furnace_duplicates[name] and not generator_recipe(name, recipe, active) and not missing_mod then
			for _, pair in ipairs(active) do
				local reads, makes = recipe_mentions(recipe, pair)
				if (reads or makes) and decision == nil then
					local action = reads and makes and "reads and makes" or (reads and "reads" or "makes")
					warning(warnings, pair, "recipe " .. name .. " " .. action .. " " .. pair.from)
				end
			end
		end
	end

	for name in pairs(recipes) do
		local resolved = context.decisions[name]
		if resolved and resolved.enabled then
			local decision = resolved.value
			local recipe = raw_recipes[name]
			if not recipe then
				local pair = warning_pair(active, nil, has_set(decision) and decision.set)
				if pair then
					warning(warnings, pair, "recipe " .. name .. " has a decision but does not exist")
				end
			elseif not recipe_touches_active(recipe, active) then
				local pair = warning_pair(active, recipe, has_set(decision) and decision.set)
				if pair then
					warning(warnings, pair, "recipe " .. name .. " has a decision but does not touch an active from")
				end
			elseif has_set(decision) and context.set_results[name] and not context.set_results[name].valid then
				local pair = warning_pair(active, recipe, decision.set)
				if pair then
					warning(warnings, pair, "recipe " .. name .. " " .. context.set_results[name].reason)
				end
			elseif has_set(decision) and not set_matches(recipe, decision.set) then
				local pair = warning_pair(active, recipe, decision.set)
				if pair then
					warning(warnings, pair, "recipe " .. name .. " set.from does not match")
				end
			elseif decision ~= nil and decision ~= "keep" and decision ~= "remove"
				and not (type(decision) == "table" and (decision.replace or decision.set)) then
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
					local makes_pair = makes_from_with_keep_or_set(context, pair)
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

function audit.build_action_plan(active, source, context)
	context = context or audit.prepare(active, source)
	local actions = {}
	local recipes = data.raw.recipe or {}
	for name in pairs(source.recipes or {}) do
		local resolved = context.decisions[name]
		local decision = resolved and resolved.value
		local recipe = recipes[name]
		if resolved and resolved.enabled and decision and recipe and recipe_touches_active(recipe, active) then
			if decision == "remove" then
				actions[name] = {kind = "remove"}
			elseif type(decision) == "table" and decision.replace then
				actions[name] = {kind = "replace", target = decision.replace}
			elseif has_set(decision) and set_matches(recipe, decision.set) and not context.set_results[name] then
				actions[name] = {kind = "set", value = decision.set.to}
			end
		end
	end
	for _, pair in ipairs(active) do
		if pair.kind == "items" then
			local old = "umr_interface_" .. pair.from .. "_recipe"
			local kept = "umr_interface_" .. pair.to .. "_recipe"
			if pair.runtime then
				if recipes[old] then
					context.skip_rename[old] = true
					if recipes[kept] then
						actions[old] = {kind = "replace", target = kept, generated = "UMR"}
					end
				end
			elseif recipes[old] and recipes[kept] then
				actions[old] = {kind = "remove", generated = "UMR"}
			end
		end
	end
	return actions, context
end

return audit
