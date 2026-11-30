local hidden_splitters = {}

-- Krastorio 2 unlocks the superior splitter in kr-logistic-5. lane-balancers
-- also creates a superior lane splitter and unlocks it in ribbonia-tech-lane-splitter
-- (data.lua:201-212, generated from the splitter recipe at data.lua:27-52), so
-- its unlock and the crush/yeet recipe unlocks move to kr-logistic-5. Unlocks
-- for the hidden advanced lane splitter are removed, as is kr-advanced-loader
-- from hidden kr-logistic-4. The lane splitter recipe is hidden when its
-- underlying splitter item is hidden; its upgrade chain skips that entity.

local function is_unlock(effect, recipe_name)
	return effect and effect.type == "unlock-recipe" and effect.recipe == recipe_name
end

local function has_unlock(technology, recipe_name)
	for _, effect in ipairs(technology.effects or {}) do
		if is_unlock(effect, recipe_name) then
			return true
		end
	end
	return false
end

local function move_unlock(technologies, source_name, target_name, recipe_name)
	local source = technologies[source_name]
	local target = technologies[target_name]
	if not source or not target then
		return
	end

	local removed = 0
	local moved_effect
	local effects = source.effects or {}
	for index = #effects, 1, -1 do
		local effect = effects[index]
		if is_unlock(effect, recipe_name) then
			moved_effect = moved_effect or effect
			table.remove(effects, index)
			removed = removed + 1
		end
	end
	if removed == 0 then
		return
	end

	if has_unlock(target, recipe_name) then
		log("razi-protocol: removed duplicate unlock-recipe for " .. recipe_name .. " from " .. source_name .. "; " .. target_name .. " already unlocks it")
	else
		target.effects = target.effects or {}
		table.insert(target.effects, moved_effect)
		log("razi-protocol: moved unlock-recipe for " .. recipe_name .. " from " .. source_name .. " to " .. target_name)
	end
end

local function remove_unlock(technology, technology_name, recipe_name)
	if not technology then
		return
	end

	local effects = technology.effects or {}
	local removed = 0
	for index = #effects, 1, -1 do
		if is_unlock(effects[index], recipe_name) then
			table.remove(effects, index)
			removed = removed + 1
		end
	end
	if removed > 0 then
		log("razi-protocol: removed unlock-recipe for " .. recipe_name .. " from " .. technology_name)
	end
end

function hidden_splitters.data_final_fixes()
	local technologies = data.raw.technology or {}
	local ribbonia = technologies["ribbonia-tech-lane-splitter"]
	if ribbonia and technologies["kr-logistic-5"] then
		for _, recipe_name in ipairs({
			"kr-superior-lane-splitter",
			"kr-crush-kr-superior-lane-splitter",
			"yeet-item-kr-superior-lane-splitter",
		}) do
			move_unlock(technologies, "ribbonia-tech-lane-splitter", "kr-logistic-5", recipe_name)
		end
	end

	if ribbonia then
		remove_unlock(ribbonia, "ribbonia-tech-lane-splitter", "kr-crush-kr-advanced-lane-splitter")
		remove_unlock(ribbonia, "ribbonia-tech-lane-splitter", "yeet-item-kr-advanced-lane-splitter")
	end

	local kr_logistic_4 = technologies["kr-logistic-4"]
	if kr_logistic_4 and kr_logistic_4.hidden then
		remove_unlock(kr_logistic_4, "kr-logistic-4", "kr-advanced-loader")
	end

	local lane_splitters = data.raw["lane-splitter"] or {}
	local removed = {}

	for name, lane_splitter in pairs(lane_splitters) do
		local recipe = data.raw.recipe and data.raw.recipe[name]
		local ingredients = recipe and recipe.ingredients or {}
		local ingredient = #ingredients == 1 and ingredients[1] or nil
		local splitter_name = ingredient and ingredient.name --[[@as string?]]
		local splitter_item = splitter_name and data.raw.item and data.raw.item[splitter_name] or nil

		if recipe and ingredient and splitter_item and splitter_item.hidden and not recipe.hidden then
			recipe.hidden = true
			recipe.enabled = false
			removed[name] = ingredient.name
			for _, other in pairs(lane_splitters) do
				if other.next_upgrade == name then
					other.next_upgrade = lane_splitter.next_upgrade
				end
			end
		end
	end

	local unlocks = {}
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and effect.type == "unlock-recipe" and removed[effect.recipe] then
				table.remove(effects, index)
				unlocks[effect.recipe] = (unlocks[effect.recipe] or 0) + 1
			end
		end
	end

	for name, splitter_name in pairs(removed) do
		log("razi-protocol: " .. name .. " hidden: its splitter " .. splitter_name .. " is hidden, "
			.. (unlocks[name] or 0) .. " unlocks removed")
	end
end

return hidden_splitters
