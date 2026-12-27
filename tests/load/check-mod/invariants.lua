-- Rules on the finished prototypes that tests on stubs cannot see: each one found a bug after a release.
-- check(raw, exceptions) returns the problems as strings; exceptions.lua lists the accepted cases with a reason.
local M = {}

local item_types = {
	"item", "ammo", "capsule", "gun", "item-with-entity-data", "item-with-label", "item-with-inventory",
	"blueprint-book", "item-with-tags", "selection-tool", "blueprint", "copy-paste-tool", "deconstruction-item",
	"spidertron-remote", "upgrade-item", "tool", "armor", "repair-tool", "module", "rail-planner",
	"space-platform-starter-pack",
}

---@param value any
---@return table
local function list(value)
	if type(value) ~= "table" then
		return {}
	end
	if value.name or value.type then
		return { value }
	end
	return value
end

---@param raw table
---@return table<string, table>
local function items_of(raw)
	local items = {}
	for _, item_type in ipairs(item_types) do
		for name, item in pairs(raw[item_type] or {}) do
			items[name] = item
		end
	end
	return items
end

---@param entries table[]|nil ingredients or results
---@return string key of the sorted item names, "" without items
local function item_set(entries)
	local names, seen = {}, {}
	for _, entry in ipairs(list(entries)) do
		if type(entry) == "table" and (entry.type or "item") == "item" and entry.name and not seen[entry.name] then
			seen[entry.name] = true
			names[#names + 1] = entry.name
		end
	end
	table.sort(names)
	return table.concat(names, ",")
end

---@param recipe table
---@return boolean
local function is_recycling(name, recipe)
	if recipe.category == "recycling" then
		return true
	end
	for _, category in ipairs(list(recipe.categories)) do
		if category == "recycling" then
			return true
		end
	end
	return string.sub(name, -10) == "-recycling"
end

---@param exceptions table<string, string>|nil
---@param name string
---@param used table<string, boolean>|nil
---@return boolean
local function accepted(exceptions, name, used)
	if exceptions and exceptions[name] ~= nil then
		if used then
			used[name] = true
		end
		return true
	end
	return false
end

local function warn(exceptions, key, text, warnings, used)
	if accepted(exceptions, key, used) then
		return
	end
	warnings[#warnings + 1] = key .. ": " .. text
end

local function expected_product(product)
	local amount = product.amount
	if amount == nil then
		amount = ((product.amount_min or 0) + (product.amount_max or product.amount_min or 0)) / 2
	end
	local shared_probability = product.shared_probability
	---@type number
	local shared_chance = type(shared_probability) == "table"
		and math.max(0, (shared_probability.max or 1) - (shared_probability.min or 0)) or 1
	return (amount + (product.extra_count_fraction or 0)) * (product.independent_probability or 1) * shared_chance
end

local function product_amount(recipe, product_name, product_type)
	local total = 0
	for _, product in ipairs(list(recipe and recipe.results)) do
		if type(product) == "table" and product.name == product_name
			and (product.type or "item") == (product_type or "item") then
			total = total + expected_product(product)
		end
	end
	return total
end

local function ingredient_amount(recipe, ingredient_name, ingredient_type)
	---@type number
	local total = 0
	for _, ingredient in ipairs(list(recipe and recipe.ingredients)) do
		if type(ingredient) == "table" and (ingredient.name or ingredient[1]) == ingredient_name
			and (ingredient.type or "item") == (ingredient_type or "item") then
			if type(ingredient.amount) == "number" then
				total = total + ingredient.amount
			else
				total = total + ((ingredient.amount_min or 0)
					+ (ingredient.amount_max or ingredient.amount_min or 0)) / 2
			end
		end
	end
	return total
end

-- The gate's finished routes and orbits must not retain spawns below the levels it gates.
function M.asteroid_levels(raw, levels, gate, mode, exceptions, warnings, used)
	exceptions, warnings, used = exceptions or {}, warnings or {}, used or {}
	levels.prepare_routes(raw["space-connection"])
	for route_name, route in pairs(raw["space-connection"] or {}) do
		local force_all = gate.before_railgun_on_crucible_path(route)
		for _, definition in ipairs(route.asteroid_spawn_definitions or {}) do
			if gate.is_huge(definition) then
				for _, point in ipairs(definition.spawn_points or {}) do
					local distance = type(point) == "table" and (point.distance or point[1])
					local probability = type(point) == "table" and (point.probability or 1) or 1
					if probability > 0 and (force_all or type(distance) == "number"
						and levels.route_level(route, distance, mode) < gate.minimum_level) then
						local key = route_name .. "/" .. definition.asteroid
						local reason = force_all and "huge asteroid remains on the Crucible path before railgun"
							or "huge asteroid spawn point is below route level " .. gate.minimum_level
						warn(exceptions, key, reason, warnings, used)
						break
					end
				end
			end
		end
	end
	for _, kind in ipairs({ "planet", "space-location" }) do
		for name, location in pairs(raw[kind] or {}) do
			for _, definition in ipairs(location.asteroid_spawn_definitions or {}) do
				local size = type(definition) == "table" and gate.more_asteroids_size[definition.asteroid]
				local minimum = size and gate.orbit_levels[size]
				if minimum and gate.orbit_level(name, mode) < minimum then
					warn(exceptions, name .. "/" .. definition.asteroid,
						"Razi More Asteroids " .. size .. " asteroid is below orbit level " .. minimum, warnings, used)
				end
			end
		end
	end
	return warnings, used
end

-- Compare the final exchange prototype with the source recipe after all compatibility mods have edited both.
function M.exchanges(raw, rules, exceptions, warnings, used)
	exceptions, warnings, used = exceptions or {}, warnings or {}, used or {}
	for _, rule in ipairs(rules or {}) do
		local exchange, source = (raw.recipe or {})[rule.name], (raw.recipe or {})[rule.source]
		if exchange and source then
			local source_output, exchange_output = product_amount(source, rule.product), product_amount(exchange, rule.product)
			for _, ingredient in ipairs(list(source.ingredients)) do
				local name = type(ingredient) == "table" and (ingredient.name or ingredient[1])
				local kind = type(ingredient) == "table" and (ingredient.type or "item") or "item"
				local source_input = name and ingredient_amount(source, name, kind) or 0
				local exchange_input = name and ingredient_amount(exchange, name, kind) or 0
				if source_input > 0 and exchange_input > 0
					and exchange_output / exchange_input + 1e-9 < source_output / source_input then
					warn(exceptions, rule.name,
						"product " .. rule.product .. " yield per " .. name .. " is below source recipe " .. rule.source,
						warnings, used)
					break
				end
			end
		end
	end
	return warnings, used
end

-- Find Razi recipes that return no more of their sole product than they consume.
function M.self_consumption(raw, exceptions, warnings, used)
	exceptions, warnings, used = exceptions or {}, warnings or {}, used or {}
	for name, recipe in pairs(raw.recipe or {}) do
		if string.sub(name, 1, 5) == "razi-" and not is_recycling(name, recipe) then
			local outputs, other = {}, false
			for _, product in ipairs(list(recipe.results)) do
				if type(product) == "table" and product.name then
					local key = (product.type or "item") .. ":" .. product.name
					outputs[key] = (outputs[key] or 0) + expected_product(product)
				end
			end
			for key, output in pairs(outputs) do
				local kind, product_name = key:match("^([^:]+):(.*)$")
				local consumed = ingredient_amount(recipe, product_name, kind)
				if consumed > 0 then
					for other_key in pairs(outputs) do
						if other_key ~= key then other = true end
					end
					if not other and output <= consumed + 1e-9 then
						warn(exceptions, name, "returns no more " .. product_name .. " than it consumes", warnings, used)
					end
				end
			end
		end
	end
	return warnings, used
end

local function prerequisite_closure(name, technologies, cache)
	if cache[name] then return cache[name] end
	local seen, queue = {}, {}
	local technology = technologies[name]
	for _, prerequisite in ipairs(list(technology and technology.prerequisites)) do
		local prerequisite_name = type(prerequisite) == "table" and (prerequisite.name or prerequisite[1]) or prerequisite
		if type(prerequisite_name) == "string" and not seen[prerequisite_name] then
			seen[prerequisite_name] = true
			queue[#queue + 1] = prerequisite_name
		end
	end
	local index = 1
	while queue[index] do
		local current = technologies[queue[index]]
		index = index + 1
		for _, prerequisite in ipairs(list(current and current.prerequisites)) do
			local prerequisite_name = type(prerequisite) == "table" and (prerequisite.name or prerequisite[1]) or prerequisite
			if type(prerequisite_name) == "string" and not seen[prerequisite_name] then
				seen[prerequisite_name] = true
				queue[#queue + 1] = prerequisite_name
			end
		end
	end
	cache[name] = seen
	return seen
end
local campaign_stage = { calidus = 1, solaris = 2, nyxaris = 2, vibrant = 3, vespera = 3,
	beetlejuice = 4, umbra = 4, finale = 5 }

local function world_discovery_technologies(raw, world)
	local result = {}
	for name, technology in pairs(raw.technology or {}) do
		if not technology.hidden then
			for _, effect in ipairs(list(technology.effects)) do
				if effect.type == "unlock-space-location" and effect.space_location == world then
					result[#result + 1] = name
					break
				end
			end
		end
	end
	table.sort(result)
	return result
end

-- Validate the campaign milestone graph against the same computed research set as reachability.
function M.journal_order(raw, computed, quests, chapters, exceptions, warnings, used)
	exceptions, warnings, used = exceptions or {}, warnings or {}, used or {}
	local chapter_exists, tech_stage, quest_by_id, milestone_techs = {}, {}, {}, {}
	for _, chapter in ipairs(chapters or {}) do chapter_exists[chapter.id] = true end
	for _, quest in ipairs(quests or {}) do
		quest_by_id[quest.id] = quest
		local stage = campaign_stage[quest.chapter]
		local candidates = quest.world and world_discovery_technologies(raw, quest.world)
			or (quest.tech and (raw.technology or {})[quest.tech]
				and (not (raw.technology or {})[quest.tech].hidden or quest.id == "first-signal") and { quest.tech }) or {}
		milestone_techs[quest.id] = candidates
		if stage then
			for _, tech in ipairs(candidates) do
				tech_stage[tech] = math.min(tech_stage[tech] or stage, stage)
			end
		end
	end
	for chapter in pairs(campaign_stage) do
		if not chapter_exists[chapter] then
			warn(exceptions, chapter, "campaign chapter is missing", warnings, used)
		end
	end

	for _, quest in ipairs(quests or {}) do
		local stage = campaign_stage[quest.chapter]
		---@type string[]
		local candidates = milestone_techs[quest.id] or {}
		if #candidates > 0 then
			local later_messages, reverse_messages, unreachable_messages = {}, {}, {}
			local later_count, reverse_count, unreachable_count = 0, 0, 0
			for _, tech_name in ipairs(candidates) do
				assert((raw.technology or {})[tech_name])
				local later
				if stage then
					for prerequisite in pairs(prerequisite_closure(tech_name, raw.technology or {}, {})) do
						if tech_stage[prerequisite] and tech_stage[prerequisite] > stage then
							later = prerequisite
							break
						end
					end
				end
				if later then later_count = later_count + 1 end
				if later then later_messages[#later_messages + 1] = tech_name .. " requires later milestone " .. later end
				local required_messages = {}
				for _, required_id in ipairs(quest.requires or {}) do
					if quest_by_id[required_id] then
						local required_candidates = milestone_techs[required_id] or {}
						local all_required_depend = #required_candidates > 0
						for _, required_tech in ipairs(required_candidates) do
							if required_tech == tech_name
								or not prerequisite_closure(required_tech, raw.technology or {}, {})[tech_name] then
								all_required_depend = false
							end
						end
						if all_required_depend then
							for _, required_tech in ipairs(required_candidates) do
								required_messages[#required_messages + 1] = required_tech .. " requires its own milestone " .. tech_name
							end
						end
					end
				end
				if #required_messages > 0 then
					reverse_count = reverse_count + 1
					for _, message in ipairs(required_messages) do reverse_messages[#reverse_messages + 1] = message end
				end
				if not (computed.technologies or {})[tech_name] then
					unreachable_count = unreachable_count + 1
					unreachable_messages[#unreachable_messages + 1] = tech_name .. " is not researchable by reachability"
				end
			end
			local applicable = not stage and 0 or #candidates
			local messages = {}
			if later_count == applicable and later_count > 0 then
				for _, message in ipairs(later_messages) do messages[#messages + 1] = message end
			end
			if reverse_count == #candidates then
				for _, message in ipairs(reverse_messages) do messages[#messages + 1] = message end
			end
			if unreachable_count == #candidates then
				for _, message in ipairs(unreachable_messages) do messages[#messages + 1] = message end
			end
			if #messages > 0 then
				table.sort(messages)
				warn(exceptions, quest.id, table.concat(messages, "; "), warnings, used)
			end
		end
	end
	return warnings, used
end

-- Keep the mod-specific research exceptions identical across invariant and reachability checks.
function M.active_script_researched(exceptions, active_mods)
	if active_mods and active_mods["lignumis"] and not active_mods["space-is-fake"] then
		return (exceptions and exceptions.script_researched) or {}
	end
	return {}
end

-- K2. The recycler builds X-recycling from the first recipe it finds for X. When a mod adds another recipe for X
-- (an alternative, a compatibility recipe), X-recycling may return that recipe's ingredients instead of X's own.
---@param raw table
---@param exceptions table<string, string>|nil item names
---@param problems string[]
---@param used table<string, boolean>|nil
function M.recycling(raw, exceptions, problems, used)
	local recipes = raw.recipe or {}
	local items = items_of(raw)
	local producers = {}
	for name, recipe in pairs(recipes) do
		if not is_recycling(name, recipe) then
			for _, result in ipairs(list(recipe.results)) do
				if type(result) == "table" and (result.type or "item") == "item" and result.name then
					producers[result.name] = producers[result.name] or {}
					producers[result.name][#producers[result.name] + 1] = name
				end
			end
		end
	end

	for name, recipe in pairs(recipes) do
		local item = string.sub(name, 1, -11)
		local own = string.sub(name, -10) == "-recycling" and recipes[item]
		if own and items[item] then
			local returned = item_set(recipe.results)
			if returned ~= item and returned ~= item_set(own.ingredients) then
				local sources = producers[item] or {}
				table.sort(sources)
				for _, source in ipairs(sources) do
					if source ~= item and item_set(recipes[source].ingredients) == returned then
						if not accepted(exceptions, item, used) then
							problems[#problems + 1] = name .. " returns the ingredients of recipe " .. source
								.. ", not of recipe " .. item
						end
						break
					end
				end
			end
		end
	end
end

---@param copy any
---@param original any
---@return string|nil the names of the original's list the copy lacks; a copy may add its own
local function lost_names(copy, original)
	local kept, lost = {}, {}
	for _, name in ipairs(list(copy)) do
		kept[tostring(name)] = true
	end
	for _, name in ipairs(list(original)) do
		if not kept[tostring(name)] then
			lost[#lost + 1] = tostring(name)
		end
	end
	table.sort(lost)
	return #lost > 0 and ("lacks " .. table.concat(lost, ", ")) or nil
end

---@param condition table
---@return string
local function condition_text(condition)
	return tostring(condition.property) .. " " .. tostring(condition.min or "-") .. ".." .. tostring(condition.max or "-")
end

---@param copy any
---@param original any
---@return string|nil the conditions of the original the copy does not keep; a copy may add its own
local function lost_conditions(copy, original)
	local kept, lost = {}, {}
	for _, condition in ipairs(list(copy)) do
		kept[condition_text(condition)] = true
	end
	for _, condition in ipairs(list(original)) do
		if not kept[condition_text(condition)] then
			lost[#lost + 1] = condition_text(condition)
		end
	end
	table.sort(lost)
	return #lost > 0 and ("lacks " .. table.concat(lost, ", ")) or nil
end

---@param copy any
---@param original any
---@return string|nil the category names that differ between the copy and original
local function same_categories(copy, original)
	local missing = lost_names(copy, original)
	if missing then
		return missing
	end
	local added = lost_names(original, copy)
	return added and ("adds " .. added:sub(#"lacks " + 1)) or nil
end

---@param copy any
---@param original any
---@return string|nil
local function same_value(copy, original)
	if type(copy) ~= type(original) then
		return "differs"
	end
	if type(copy) ~= "table" then
		return copy ~= original and "differs" or nil
	end
	for key, value in pairs(copy) do
		if same_value(value, original[key]) then
			return "differs"
		end
	end
	for key in pairs(original) do
		if copy[key] == nil then
			return "differs"
		end
	end
	return nil
end

-- Tenebris intentionally speeds its bioluminescent copies up: assembling machines and furnaces by 1.5, rocket silos by 2.
local function same_bioluminescent_speed(copy, original, type_name)
	if copy == original then
		return nil
	end
	local multiplier = type_name == "rocket-silo" and 2
		or (type_name == "assembling-machine" or type_name == "furnace") and 1.5
	if multiplier and type(copy) == "number" and type(original) == "number"
		and math.abs(copy - original * multiplier) <= 1e-9 then
		return nil
	end
	return "differs"
end

---@param prototype table
---@param path string
---@return any
local function field_value(prototype, path)
	for field in string.gmatch(path, "[^%.]+") do
		if type(prototype) ~= "table" then
			return nil
		end
		prototype = prototype[field]
	end
	return prototype
end

local umr_productivity_machines = {
	umr_crafting_entity = true,
	umr_crafting_entity_2 = true,
	umr_furnace_entity = true,
	umr_furnace_entity_2 = true,
	umr_heavyforge_entity = true,
}

-- K3. Rabbasca and Tenebris copy machines before some Razi data-final-fixes. Categories must stay the same both ways;
-- the other lists may gain copy-specific entries, but they may not lose any from the original.
local copy_rules = {
	{ prefix = "harene-infused-", fields = {
		{ name = "crafting_categories", compare = same_categories },
		{ name = "inputs", compare = lost_names },
		{ name = "surface_conditions", compare = lost_conditions },
		{ name = "crafting_speed", compare = same_value },
		{ name = "distribution_effectivity", compare = same_value, originals = { ["ribbonia-beacon"] = true } },
	} },
	{ prefix = "bioluminescent-", fields = {
		{ name = "crafting_categories", compare = same_categories },
		{ name = "inputs", compare = lost_names },
		{ name = "crafting_speed", compare = same_bioluminescent_speed },
		{ name = "effect_receiver.base_effect", compare = same_value, originals = umr_productivity_machines },
	} },
}

---@param raw table
---@param exceptions table<string, string>|nil "<copy name>.<field>"
---@param problems string[]
---@param used table<string, boolean>|nil
function M.copies(raw, exceptions, problems, used)
	local skipped = { recipe = true, technology = true }
	for _, item_type in ipairs(item_types) do
		skipped[item_type] = true
	end
	for type_name, prototypes in pairs(raw) do
		if type(prototypes) == "table" and not skipped[type_name] then
			for _, rule in ipairs(copy_rules) do
				for name, copy in pairs(prototypes) do
					local original_name = string.sub(name, 1, #rule.prefix) == rule.prefix
						and string.sub(name, #rule.prefix + 1)
					local original = original_name and prototypes[original_name]
					if type(original) == "table" and type(copy) == "table" then
						for _, field in ipairs(rule.fields) do
							if not field.originals or field.originals[original_name] then
								local difference = field.compare(field_value(copy, field.name),
									field_value(original, field.name), type_name)
								if difference then
									local key = name .. "." .. field.name
									if not accepted(exceptions, key, used) then
										problems[#problems + 1] = type_name .. " " .. name .. " has another "
											.. field.name .. " than " .. original_name .. ": " .. difference
									end
								end
							end
						end
					end
				end
			end
		end
	end
end

-- Nuclear Steps forbids trains on the tiles that items place on empty space, but only for those it sees; razi relies on
-- it since it dropped its own rule.
---@param raw table
---@param problems string[]
function M.space_train_tiles(raw, problems)
	for name, item in pairs(raw.item or {}) do
		local place = item.place_as_tile
		local condition = place and place.condition
		if condition and condition.layers and condition.layers.empty_space and place.invert then
			local tile = raw.tile and raw.tile[place.result]
			local layers = tile and tile.collision_mask and tile.collision_mask.layers
			if tile and not (layers and layers.forbid_space_train) then
				problems[#problems + 1] = "tile " .. place.result .. " (placed by " .. name
					.. " on empty space) lets space trains in"
			end
		end
	end
end

-- K4. A visible item that no recipe the player can unlock makes and nothing else gives: hide it or give it a recipe.
---@param raw table
---@param exceptions table<string, string>|nil item names
---@param problems string[]
---@param used table<string, boolean>|nil
function M.unobtainable(raw, exceptions, problems, used)
	local recipes = raw.recipe or {}
	local unlocked = {}
	for name, recipe in pairs(recipes) do
		if recipe.enabled ~= false then
			unlocked[name] = true
		end
	end
	for _, technology in pairs(raw.technology or {}) do
		if not technology.hidden and technology.enabled ~= false then
			for _, effect in ipairs(list(technology.effects)) do
				if effect.type == "unlock-recipe" and effect.recipe then
					unlocked[effect.recipe] = true
				end
			end
		end
	end

	local sources = {}
	local function add(name)
		if type(name) == "string" then
			sources[name] = true
		end
	end
	for name, recipe in pairs(recipes) do
		if unlocked[name] and not recipe.hidden and not recipe.parameter and not is_recycling(name, recipe) then
			for _, result in ipairs(list(recipe.results)) do
				if type(result) == "table" and (result.type or "item") == "item" then
					add(result.name)
				end
			end
		end
	end

	local items = items_of(raw)
	local item_type = {}
	for _, name in ipairs(item_types) do
		item_type[name] = true
	end
	for type_name, prototypes in pairs(raw) do
		if type(prototypes) == "table" then
			for _, prototype in pairs(prototypes) do
				if type(prototype) == "table" then
					local minable = prototype.minable
					if type(minable) == "table" and not item_type[type_name] then
						add(minable.result)
						for _, result in ipairs(list(minable.results)) do
							if type(result) == "table" then
								add(result.name)
							end
						end
					end
					-- loot is a list of item products in 2.1 (name); 2.0 called the field item
					for _, loot in ipairs(list(prototype.loot)) do
						if type(loot) == "table" then
							add(loot.name or loot.item)
						end
					end
					-- a machine with a fixed recipe makes its results even when the recipe is hidden
					local fixed = type(prototype.fixed_recipe) == "string" and recipes[prototype.fixed_recipe]
					if fixed then
						for _, result in ipairs(list(fixed.results)) do
							if type(result) == "table" and (result.type or "item") == "item" then
								add(result.name)
							end
						end
					end
					-- shortcuts and key bindings that give an item (remotes, the bunnyhop engine)
					if type_name == "shortcut" or type_name == "custom-input" then
						add(prototype.item_to_spawn)
					end
					add(prototype.spoil_result)
					add(prototype.burnt_result)
					add(prototype.plant_result)
					for _, product in ipairs(list(prototype.rocket_launch_products)) do
						if type(product) == "table" then
							add(product.name)
						end
					end
					if type_name == "asteroid-chunk" then
						add(prototype.name)
					end
				end
			end
		end
	end

	-- tools that shortcuts give (blueprints, planners, remotes) need no recipe
	local tools = { blueprint = true, ["blueprint-book"] = true, ["deconstruction-item"] = true, ["upgrade-item"] = true,
		["selection-tool"] = true, ["copy-paste-tool"] = true, ["spidertron-remote"] = true }
	for name, item in pairs(items) do
		if not tools[item.type] and not item.hidden and not item.parameter and not sources[name] then
			if not accepted(exceptions, name, used) then
				problems[#problems + 1] = "item " .. name .. " is visible, but nothing the player unlocks makes it"
			end
		end
	end
end

local function ingredient_name(ingredient)
	if type(ingredient) == "table" then
		return ingredient.name or ingredient[1]
	end
	return ingredient
end

local function research_context(raw, script_researched, used_script_researched)
	local recipes = raw.recipe or {}
	local technologies = raw.technology or {}
	local unlockers = {}
	local recipes_by_product = {}

	for technology_name, technology in pairs(technologies) do
		for _, effect in ipairs(list(technology.effects)) do
			if effect.type == "unlock-recipe" and effect.recipe then
				unlockers[effect.recipe] = unlockers[effect.recipe] or {}
				unlockers[effect.recipe][#unlockers[effect.recipe] + 1] = technology_name
			end
		end
	end

	for recipe_name, recipe in pairs(recipes) do
		if not recipe.hidden and not recipe.parameter and not is_recycling(recipe_name, recipe) then
			for _, result in ipairs(list(recipe.results)) do
				if type(result) == "table" and (result.type or "item") == "item" and result.name then
					recipes_by_product[result.name] = recipes_by_product[result.name] or {}
					recipes_by_product[result.name][#recipes_by_product[result.name] + 1] = recipe_name
				end
			end
		end
	end

	return {
		recipes = recipes,
		technologies = technologies,
		unlockers = unlockers,
		recipes_by_product = recipes_by_product,
		prerequisites = {},
		script_researched = script_researched,
		used_script_researched = used_script_researched,
	}
end

local function recipe_available_before(recipe_name, technology_name, context)
	local recipe = context.recipes[recipe_name]
	if not recipe or recipe.hidden or recipe.parameter or is_recycling(recipe_name, recipe) then
		return false
	end
	if recipe.enabled ~= false then
		return true
	end

	for _, unlocker_name in ipairs(context.unlockers[recipe_name] or {}) do
		local unlocker = context.technologies[unlocker_name]
		if unlocker and not unlocker.hidden and unlocker_name ~= technology_name then
			local prerequisites = prerequisite_closure(unlocker_name, context.technologies, context.prerequisites)
			if not prerequisites[technology_name] and unlocker.enabled ~= false then
				return true
			end
		end
	end

	for _, unlocker_name in ipairs(context.unlockers[recipe_name] or {}) do
		local unlocker = context.technologies[unlocker_name]
		if unlocker and not unlocker.hidden and unlocker_name ~= technology_name then
			local prerequisites = prerequisite_closure(unlocker_name, context.technologies, context.prerequisites)
			if not prerequisites[technology_name]
				and accepted(context.script_researched, unlocker_name, context.used_script_researched) then
				return true
			end
		end
	end
	return false
end

local function research_has_unit(technology)
	return type(technology) == "table" and not technology.hidden and technology.enabled ~= false
		and technology.unit and not technology.research_trigger
end

local function has_input(inputs, name)
	for _, input in ipairs(list(inputs)) do
		if ingredient_name(input) == name then
			return true
		end
	end
	return false
end

-- K5. A visible research needs a lab that accepts all its packs and can be built before that research.
---@param raw table
---@param exceptions table<string, string>|nil technology names
---@param problems string[]
---@param used table<string, boolean>|nil
function M.labs(raw, exceptions, problems, used, script_researched, used_script_researched)
	local context = research_context(raw, script_researched, used_script_researched)
	local items = items_of(raw)
	local placeable_items = {}
	for item_name, item in pairs(items) do
		if not item.hidden and item.place_result then
			placeable_items[item.place_result] = placeable_items[item.place_result] or {}
			placeable_items[item.place_result][#placeable_items[item.place_result] + 1] = item_name
		end
	end

	for technology_name, technology in pairs(context.technologies) do
		if research_has_unit(technology) then
			local packs, pack_names = {}, {}
			for _, ingredient in ipairs(list(technology.unit.ingredients)) do
				local name = ingredient_name(ingredient)
				if name then
					packs[#packs + 1] = name
					pack_names[#pack_names + 1] = tostring(name)
				end
			end

			local has_lab = false
			for lab_name, lab in pairs(raw.lab or {}) do
				if not lab.hidden then
					local accepts_all = true
					for _, pack in ipairs(packs) do
						if not has_input(lab.inputs, pack) then
							accepts_all = false
							break
						end
					end

					if accepts_all then
						for _, item_name in ipairs(placeable_items[lab_name] or {}) do
							for _, recipe_name in ipairs(context.recipes_by_product[item_name] or {}) do
								if recipe_available_before(recipe_name, technology_name, context) then
									has_lab = true
									break
								end
							end
							if has_lab then
								break
							end
						end
					end
				end
				if has_lab then
					break
				end
			end

			if not has_lab and not accepted(exceptions, technology_name, used) then
				problems[#problems + 1] = technology_name .. ": no lab built before it takes all of "
					.. table.concat(pack_names, ", ")
			end
		end
	end
end

-- K6. A research pack needs an earlier recipe or an accessible agricultural harvest source.
---@param raw table
---@param exceptions table<string, string>|nil "<technology>/<pack>"
---@param problems string[]
---@param used table<string, boolean>|nil
function M.pack_order(raw, exceptions, problems, used, script_researched, used_script_researched)
	local context = research_context(raw, script_researched, used_script_researched)
	local plants_by_pack = {}
	for plant_name, plant in pairs(raw.plant or {}) do
		local minable = plant.minable
		if type(minable) == "table" then
			local function add_plant_product(product_name, product_type)
				if product_name and (product_type or "item") == "item" then
					plants_by_pack[product_name] = plants_by_pack[product_name] or {}
					plants_by_pack[product_name][plant_name] = true
				end
			end
			add_plant_product(minable.result, "item")
			for _, result in ipairs(list(minable.results)) do
				if type(result) == "table" then
					add_plant_product(result.name, result.type)
				end
			end
		end
	end

	local seeds_by_plant = {}
	local tower_items_by_name = {}
	for item_name, item in pairs(items_of(raw)) do
		if item.plant_result then
			seeds_by_plant[item.plant_result] = seeds_by_plant[item.plant_result] or {}
			seeds_by_plant[item.plant_result][#seeds_by_plant[item.plant_result] + 1] = item_name
		end
		if item.place_result then
			tower_items_by_name[item.place_result] = tower_items_by_name[item.place_result] or {}
			tower_items_by_name[item.place_result][#tower_items_by_name[item.place_result] + 1] = item_name
		end
	end

	local towers = {}
	for tower_name, tower in pairs(raw["agricultural-tower"] or {}) do
		if not tower.hidden then
			towers[#towers + 1] = { name = tower_name, prototype = tower }
		end
	end

	local function harvest_available_before(pack, technology_name)
		for plant_name in pairs(plants_by_pack[pack] or {}) do
			for _, seed_name in ipairs(seeds_by_plant[plant_name] or {}) do
				local seed_available = false
				for _, recipe_name in ipairs(context.recipes_by_product[seed_name] or {}) do
					if recipe_available_before(recipe_name, technology_name, context) then
						seed_available = true
						break
					end
				end
				if seed_available then
					for _, tower in ipairs(towers) do
						if tower.prototype.accepted_seeds == nil
							or has_input(tower.prototype.accepted_seeds, seed_name) then
							for _, item_name in ipairs(tower_items_by_name[tower.name] or {}) do
								for _, recipe_name in ipairs(context.recipes_by_product[item_name] or {}) do
									if recipe_available_before(recipe_name, technology_name, context) then
										return true
									end
								end
							end
						end
					end
				end
			end
		end
		return false
	end

	for technology_name, technology in pairs(context.technologies) do
		if research_has_unit(technology) then
			for _, ingredient in ipairs(list(technology.unit.ingredients)) do
				local pack = ingredient_name(ingredient)
				if type(pack) == "string" then
					local available = false
					for _, recipe_name in ipairs(context.recipes_by_product[pack] or {}) do
						if recipe_available_before(recipe_name, technology_name, context) then
							available = true
							break
						end
					end
					if not available then
						available = harvest_available_before(pack, technology_name)
					end

					local key = technology_name .. "/" .. pack
					if not available and not accepted(exceptions, key, used) then
						problems[#problems + 1] = key .. ": no recipe of the pack before it or accessible harvest source"
					end
				end
			end
		end
	end
end

local function pipe_categories(connection)
	local categories = connection.connection_category
	if categories == nil then
		return { "default" }
	end
	if type(categories) == "string" then
		return { categories }
	end
	if type(categories) == "table" then
		return categories
	end
	return {}
end

local function takes_category(connection, wanted)
	if type(connection) ~= "table" then
		return false
	end
	if connection.connection_type ~= nil and connection.connection_type ~= "normal" then
		return false
	end
	for _, category in ipairs(pipe_categories(connection)) do
		if category == wanted then
			return true
		end
	end
	return false
end

-- K7. Krastorio 2 steel pipes connect only to ports with kr-steel-pipe. Mods can erase the category after K2
-- adds it to default ports, or use the string form K2 skips. Stubs cannot expose the missing in-game connection.
---@param raw table
---@param exceptions table<string, string>|nil prototype names
---@param problems string[]
---@param used table<string, boolean>|nil
function M.steel_pipes(raw, exceptions, problems, used)
	if not raw.pipe or not raw.pipe["kr-steel-pipe"] then
		return
	end
	for prototype_type, prototypes in pairs(raw) do
		if prototype_type ~= "pipe" and prototype_type ~= "pipe-to-ground" and prototype_type ~= "burner-generator"
			and type(prototypes) == "table" then
			for name, prototype in pairs(prototypes) do
				if type(prototype) == "table" then
					local missing = false
					local function inspect(box)
						if type(box) == "table" and type(box.pipe_connections) == "table" then
							for _, connection in pairs(box.pipe_connections) do
								if takes_category(connection, "default") and not takes_category(connection, "kr-steel-pipe") then
									missing = true
								end
							end
						end
					end
					for _, field in ipairs({ "fluid_box", "input_fluid_box", "output_fluid_box", "fuel_fluid_box", "oxidizer_fluid_box" }) do
						inspect(prototype[field])
					end
					if type(prototype.fluid_boxes) == "table" then
						for _, box in pairs(prototype.fluid_boxes) do
							inspect(box)
						end
					end
					local energy_source = prototype.energy_source
					if type(energy_source) == "table" and energy_source.type == "fluid" then
						inspect(energy_source.fluid_box)
						inspect(energy_source.output_fluid_box)
					end
					if missing and not accepted(exceptions, name, used) then
						problems[#problems + 1] = prototype_type .. " " .. name .. " takes normal pipes but not steel pipes"
					end
				end
			end
		end
	end
end

-- A visible recipe that starts disabled and that no technology unlocks is a dead entry in Factoriopedia. A mod may also
-- enable such a recipe from its script: it is skipped when the mod names the technology in alternative_unlock_methods.
-- Igrys (Scripts/Control/EnrichedRecipeEnable.lua) and Voidcraft (control.lua) enable their copies without the field.
---@param name string
---@param recipe table
---@param recipes table<string, table>
---@return boolean
local function script_opened_copy(name, recipe, recipes)
	for _, category in ipairs(list(recipe.categories)) do
		if category == "igrys-enriched-science-pack" then
			return true
		end
	end
	if string.sub(name, 1, 3) == "s6x" then
		for _, suffix in ipairs({ "-flx", "-coh", "-qual" }) do
			if string.sub(name, -#suffix) == suffix and recipes[string.sub(name, 1, -#suffix - 1)] then
				return true
			end
		end
	end
	return false
end

---@param raw table
---@param exceptions table<string, string>|nil
---@param problems string[]
---@param used table<string, boolean>|nil
function M.dead_recipes(raw, exceptions, problems, used)
	local opened = {}
	for _, technology in pairs(raw.technology or {}) do
		for _, effect in ipairs(list(technology.effects)) do
			if effect.type == "unlock-recipe" and effect.recipe then
				opened[effect.recipe] = true
			end
		end
	end
	for _, prototypes in pairs(raw) do
		for _, prototype in pairs(prototypes) do
			if type(prototype) == "table" and prototype.fixed_recipe then
				opened[prototype.fixed_recipe] = true
			end
		end
	end
	local recipes = raw.recipe or {}
	for name, recipe in pairs(recipes) do
		if recipe.enabled == false and not recipe.hidden and not recipe.parameter and not opened[name]
			and #list(recipe.alternative_unlock_methods) == 0 and not script_opened_copy(name, recipe, recipes)
			and not accepted(exceptions, name, used) then
			problems[#problems + 1] = "recipe " .. name .. " is disabled and no technology unlocks it"
		end
	end
end

---@param raw table
---@param exceptions table
---@param active_mods table `mods` of the data stage
---@return string[] problems
---@return string[] unused exceptions, qualified by invariant group
---@return string[] warnings
function M.check(raw, exceptions, active_mods)
	local problems = {}
	local used = { recycling = {}, copies = {}, unobtainable = {}, labs = {}, pack_order = {}, script_researched = {}, steel_pipes = {}, dead_recipes = {} }
	exceptions = exceptions or {}
	active_mods = active_mods or {}
	local script_researched = M.active_script_researched(exceptions, active_mods)
	local exception_groups = {
		recycling = exceptions.recycling,
		copies = exceptions.copies,
		unobtainable = exceptions.unobtainable,
		labs = exceptions.labs,
		pack_order = exceptions.pack_order,
		script_researched = script_researched,
		steel_pipes = exceptions.steel_pipes,
		dead_recipes = exceptions.dead_recipes,
	}
	M.recycling(raw, exceptions.recycling, problems, used.recycling)
	M.copies(raw, exceptions.copies, problems, used.copies)
	if active_mods["nuclear-steps"] then
		M.space_train_tiles(raw, problems)
	end
	M.unobtainable(raw, exceptions.unobtainable, problems, used.unobtainable)
	M.labs(raw, exceptions.labs, problems, used.labs, script_researched, used.script_researched)
	M.pack_order(raw, exceptions.pack_order, problems, used.pack_order, script_researched, used.script_researched)
	M.steel_pipes(raw, exceptions.steel_pipes, problems, used.steel_pipes)
	M.dead_recipes(raw, exceptions.dead_recipes, problems, used.dead_recipes)
	table.sort(problems)
	local unused = {}
	for _, group in ipairs({ "recycling", "copies", "unobtainable", "labs", "pack_order", "script_researched", "steel_pipes", "dead_recipes" }) do
		for name in pairs(exception_groups[group] or {}) do
			if not used[group][name] then
				unused[#unused + 1] = group .. "." .. name
			end
		end
	end
	table.sort(unused)
	return problems, unused, {}
end

return M
