-- Can the end technologies be researched with the prototypes of this load?
-- compute() grows sets of accessible items, fluids, entities, tiles, recipes and technologies until nothing is added,
-- check() names the technologies where the way to an end stops.
--
-- Blind spots: planet access and surface conditions are not checked. Scripted research triggers, and every trigger
-- kind other than craft-item, craft-fluid, mine-entity and build-entity, are assumed to be completable, because what
-- a script does is not visible in the prototypes. What a script creates is listed in exceptions.script_sources.
local M = {}

-- every other type may hold items or entities
local NOT_ITEMS = { recipe = true, technology = true, fluid = true }
local NOT_ENTITIES = { recipe = true, technology = true, fluid = true, tile = true }

---@param value any one entry or a list of entries
---@return table
local function list(value)
	if value == nil then
		return {}
	end
	if type(value) ~= "table" or value.name or value.type or value.item or value.unit then
		return { value }
	end
	return value
end

---@param value any a name, a {name = ...} table or a {name, amount} pair
---@return string|nil
local function name_of(value)
	if type(value) == "table" then
		return value.name or value[1]
	end
	return value
end

local function minable_products(prototype)
	local minable = prototype.minable
	if not minable then
		return {}
	end
	if minable.results then
		return minable.results
	end
	return minable.result and { { type = "item", name = minable.result } } or {}
end

local function product_key(product)
	return (product.type == "fluid" and "fluid:" or "item:") .. product.name
end

local function categories_of(recipe)
	return recipe.categories or { "crafting" }
end

---@return integer items
---@return integer fluids distinct names of each kind
local function count_entries(entries)
	local seen, items, fluids = {}, 0, 0
	for _, entry in ipairs(entries or {}) do
		local fluid = entry.type == "fluid"
		local key = (fluid and "fluid:" or "item:") .. name_of(entry)
		if not seen[key] then
			seen[key] = true
			if fluid then
				fluids = fluids + 1
			else
				items = items + 1
			end
		end
	end
	return items, fluids
end

local function fluid_ports(machine)
	local inputs, outputs = 0, 0
	for _, box in pairs(machine.fluid_boxes or {}) do
		if type(box) == "table" then
			local production = box.production_type
			if production == "input" or production == "input-output" then
				inputs = inputs + 1
			end
			if production == "output" or production == "input-output" then
				outputs = outputs + 1
			end
		end
	end
	return inputs, outputs
end

---@return table<string, string[]> recipe name -> technologies that unlock it, sorted
local function unlockers_of(raw)
	local unlockers = {}
	for technology_name, technology in pairs(raw.technology or {}) do
		for _, effect in ipairs(technology.effects or {}) do
			if effect.type == "unlock-recipe" then
				unlockers[effect.recipe] = unlockers[effect.recipe] or {}
				table.insert(unlockers[effect.recipe], technology_name)
			end
		end
	end
	for _, names in pairs(unlockers) do
		table.sort(names)
	end
	return unlockers
end

local function is_open(recipe_name, recipe, unlockers, technologies)
	if recipe.enabled ~= false then
		return true
	end
	for _, technology_name in ipairs(unlockers[recipe_name] or {}) do
		if technologies[technology_name] then
			return true
		end
	end
	return false
end

local function prototype_exists(raw, kind, name)
	if kind == "tile" or kind == "fluid" then
		return raw[kind] ~= nil and raw[kind][name] ~= nil
	end
	for type_name, prototypes in pairs(raw) do
		local prototype = prototypes[name]
		if prototype then
			-- every item has a stack_size, whatever its type is
			local is_item = type_name == "item" or prototype.stack_size ~= nil
			if kind == "item" and is_item or kind == "entity" and not is_item and not NOT_ENTITIES[type_name] then
				return true
			end
		end
	end
	return false
end

---@param raw table
---@param sources {kind: string, name: string, reason: string}[]|nil
---@return table[] active sources whose prototype is in this load
---@return string[] unused names of the others
function M.active_script_sources(raw, sources)
	local active, unused = {}, {}
	for _, source in ipairs(sources or {}) do
		if prototype_exists(raw, source.kind, source.name) then
			active[#active + 1] = source
		else
			unused[#unused + 1] = source.name
		end
	end
	table.sort(unused)
	return active, unused
end

---@param raw table
---@param script_researched table<string, any>|nil technologies that a script researches
---@param script_sources table[]|nil what scripts of mods create, see exceptions.lua
---@return {items: table, fluids: table, entities: table, tiles: table, recipes: table, technologies: table}
function M.compute(raw, script_researched, script_sources)
	script_researched = script_researched or {}
	local have = { items = {}, fluids = {}, entities = {}, tiles = {}, recipes = {}, technologies = {} }
	-- "item:<name>" and "fluid:<name>": what craft triggers count, and what mining the accessible resources gives
	local crafted, mined = {}, {}
	local hand_crafting, hand_mining, drill_categories = {}, {}, {}
	-- accessible machines by crafting category, fixed recipes of accessible machines, inputs of accessible labs
	local machines, fixed, labs, registered, equipment = {}, {}, {}, {}, {}
	local changed

	-- the only way into any set: the loop below runs again while something is added
	local function add(set, name)
		if name and not set[name] then
			set[name], changed = true, true
		end
	end
	local function give(products, ...)
		for _, product in ipairs(products or {}) do
			if product.name then
				add(product.type == "fluid" and have.fluids or have.items, product.name)
				for index = 1, select("#", ...) do
					add((select(index, ...)), product_key(product))
				end
			end
		end
	end

	-- a rule waits until ready() and is applied once
	local rules = {}
	local function when(ready, apply)
		rules[#rules + 1] = function()
			if not ready() then
				return false
			end
			apply()
			return true
		end
	end
	local function on(set, name, apply)
		when(function() return set[name] end, apply)
	end
	local function prototypes_of(type_name)
		return pairs(raw[type_name] or {})
	end

	local unlockers = unlockers_of(raw)
	for recipe_name, recipe in prototypes_of("recipe") do
		local item_inputs, fluid_inputs = count_entries(recipe.ingredients)
		local _, fluid_outputs = count_entries(recipe.results)
		local function has_ingredients()
			for _, ingredient in ipairs(recipe.ingredients or {}) do
				local set = ingredient.type == "fluid" and have.fluids or have.items
				if not set[name_of(ingredient)] then
					return false
				end
			end
			return true
		end
		local function has_machine()
			for _, category in ipairs(categories_of(recipe)) do
				if hand_crafting[category] and not recipe.hidden and not recipe.hide_from_player_crafting
					and fluid_inputs + fluid_outputs == 0 then
					return true
				end
				for _, machine in ipairs(machines[category] or {}) do
					-- a furnace picks its recipe by the input, so it also runs hidden recipes
					if (not recipe.hidden or machine.furnace) and machine.item_limit >= item_inputs
						and machine.fluid_inputs >= fluid_inputs and machine.fluid_outputs >= fluid_outputs then
						return true
					end
				end
			end
			return false
		end
		when(function()
			return has_ingredients()
				and (fixed[recipe_name] or is_open(recipe_name, recipe, unlockers, have.technologies) and has_machine())
		end, function()
			add(have.recipes, recipe_name)
			give(recipe.results, crafted)
		end)
	end

	local function lab_accepts(packs)
		for _, inputs in ipairs(labs) do
			local all = true
			for _, pack in ipairs(packs) do
				all = all and inputs[pack] == true
			end
			if all then
				return true
			end
		end
		return false
	end
	local function trigger_done(trigger)
		if trigger.type == "craft-item" then
			return crafted["item:" .. name_of(trigger.item)]
		elseif trigger.type == "craft-fluid" then
			return crafted["fluid:" .. name_of(trigger.fluid)]
		elseif trigger.type == "build-entity" then
			return have.entities[name_of(trigger.entity)]
		elseif trigger.type == "mine-entity" then
			for _, entity in ipairs(list(trigger.entities)) do
				local target = name_of(entity)
				if have.entities[target] then
					return true
				end
				-- the game also counts another resource that gives the same product
				local resource = raw.resource and raw.resource[target]
				for _, product in ipairs(resource and minable_products(resource) or {}) do
					if mined[product_key(product)] then
						return true
					end
				end
			end
			return false
		end
		return true
	end
	for technology_name, technology in prototypes_of("technology") do
		when(function()
			if script_researched[technology_name] then
				return true
			end
			if technology.hidden or technology.enabled == false then
				return false
			end
			for _, prerequisite in ipairs(technology.prerequisites or {}) do
				if not have.technologies[prerequisite] then
					return false
				end
			end
			-- with a trigger the game ignores the unit
			if technology.research_trigger then
				return trigger_done(technology.research_trigger)
			end
			if not technology.unit then
				return false
			end
			local packs = {}
			for _, ingredient in ipairs(technology.unit.ingredients or {}) do
				local pack = name_of(ingredient)
				if not have.items[pack] then
					return false
				end
				packs[#packs + 1] = pack
			end
			return lab_accepts(packs)
		end, function()
			add(have.technologies, technology_name)
		end)
	end

	for type_name, prototypes in pairs(raw) do
		for name, prototype in pairs(prototypes) do
			if not NOT_ITEMS[type_name] then
				local place_as_tile = prototype.place_as_tile
				if prototype.place_result or prototype.plant_result or prototype.spoil_result or prototype.burnt_result
					or place_as_tile then
					on(have.items, name, function()
						add(have.entities, prototype.place_result)
						add(have.entities, prototype.plant_result)
						add(have.items, prototype.spoil_result)
						add(have.items, prototype.burnt_result)
						add(have.tiles, place_as_tile and place_as_tile.result)
					end)
				end
				if prototype.rocket_launch_products then
					when(function() return have.items[name] and equipment.silo end, function()
						give(prototype.rocket_launch_products)
					end)
				end
			end
			if not NOT_ENTITIES[type_name] then
				for _, placer in ipairs(list(prototype.placeable_by)) do
					on(have.items, placer.item, function() add(have.entities, name) end)
				end
				if type_name ~= "resource" and type_name ~= "asteroid-chunk" then
					if prototype.minable then
						local fluid = prototype.minable.required_fluid
						when(function() return have.entities[name] and (not fluid or have.fluids[fluid]) end, function()
							give(minable_products(prototype))
						end)
					end
					if prototype.loot or prototype.corpse or prototype.result_units then
						on(have.entities, name, function()
							give(prototype.loot)
							for _, corpse in ipairs(list(prototype.corpse)) do
								add(have.entities, corpse)
							end
							for _, definition in ipairs(prototype.result_units or {}) do
								add(have.entities, definition.unit or definition[1])
							end
						end)
					end
				end
			end
		end
	end

	for name, resource in prototypes_of("resource") do
		local category = resource.category or "basic-solid"
		local fluid = resource.minable and resource.minable.required_fluid
		when(function()
			if not have.entities[name] then
				return false
			end
			-- a resource that needs a fluid cannot be mined by hand
			if fluid then
				return have.fluids[fluid] and drill_categories[category]
			end
			return hand_mining[category] or drill_categories[category]
		end, function()
			give(minable_products(resource), crafted, mined)
		end)
	end
	for name, drill in prototypes_of("mining-drill") do
		on(have.entities, name, function()
			for _, category in ipairs(drill.resource_categories or {}) do
				add(drill_categories, category)
			end
		end)
	end

	for name, tile in prototypes_of("tile") do
		on(have.tiles, name, function() give(minable_products(tile)) end)
		if tile.fluid then
			when(function() return have.tiles[name] and equipment.pump end, function()
				add(have.fluids, tile.fluid)
				add(crafted, "fluid:" .. tile.fluid)
			end)
		end
	end

	for _, machine_type in ipairs({ "assembling-machine", "furnace", "rocket-silo" }) do
		for name, prototype in prototypes_of(machine_type) do
			on(have.entities, name, function()
				add(registered, name)
				if machine_type == "rocket-silo" then
					add(equipment, "silo")
				end
				-- a machine with a fixed recipe makes nothing else
				if prototype.fixed_recipe then
					add(fixed, prototype.fixed_recipe)
					return
				end
				local inputs, outputs = fluid_ports(prototype)
				local machine = { item_limit = prototype.ingredient_count or math.huge, fluid_inputs = inputs,
					fluid_outputs = outputs, furnace = machine_type == "furnace" }
				for _, category in ipairs(prototype.crafting_categories or {}) do
					machines[category] = machines[category] or {}
					table.insert(machines[category], machine)
				end
			end)
		end
	end
	for name, lab in prototypes_of("lab") do
		on(have.entities, name, function()
			add(registered, name)
			local inputs = {}
			for _, input in ipairs(lab.inputs or {}) do
				inputs[input] = true
			end
			labs[#labs + 1] = inputs
		end)
	end
	for name in prototypes_of("offshore-pump") do
		on(have.entities, name, function() add(equipment, "pump") end)
	end
	for name in prototypes_of("asteroid-collector") do
		on(have.entities, name, function() add(equipment, "collector") end)
	end
	for _, chunk in prototypes_of("asteroid-chunk") do
		on(equipment, "collector", function() give(minable_products(chunk)) end)
	end
	-- fluid conversions; temperatures are not checked
	for _, conversion in ipairs({
		{ "boiler", "fluid_box" },
		{ "fusion-reactor", "input_fluid_box" },
		{ "fusion-generator", "input_fluid_box" },
	}) do
		for name, prototype in prototypes_of(conversion[1]) do
			local input = prototype[conversion[2]] and prototype[conversion[2]].filter
			local output = prototype.output_fluid_box and prototype.output_fluid_box.filter
			if input and output then
				when(function() return have.entities[name] and have.fluids[input] end, function()
					add(have.fluids, output)
				end)
			end
		end
	end

	-- what the character brings
	for _, character in prototypes_of("character") do
		for _, category in ipairs(character.crafting_categories or {}) do
			add(hand_crafting, category)
		end
		for _, category in ipairs(character.mining_categories or {}) do
			add(hand_mining, category)
		end
	end
	-- what the planets place; settings are per planet, a control of one planet enables nothing on another
	local autoplaced = {}
	for type_name, prototypes in pairs(raw) do
		if type_name ~= "optimized-decorative" then
			for name, prototype in pairs(prototypes) do
				if prototype.autoplace then
					autoplaced[#autoplaced + 1] =
						{ name = name, control = prototype.autoplace.control, tile = type_name == "tile" }
				end
			end
		end
	end
	for _, planet in prototypes_of("planet") do
		local map_gen = planet.map_gen_settings or {}
		local settings = map_gen.autoplace_settings or {}
		local entity_settings, tile_settings = settings.entity or {}, settings.tile or {}
		local controls = map_gen.autoplace_controls or {}
		for name in pairs(entity_settings.settings or {}) do
			add(have.entities, name)
		end
		for name in pairs(tile_settings.settings or {}) do
			add(have.tiles, name)
		end
		for _, placed in ipairs(autoplaced) do
			local own_settings = placed.tile and tile_settings or entity_settings
			if placed.control and controls[placed.control] or own_settings.treat_missing_as_default then
				add(placed.tile and have.tiles or have.entities, placed.name)
			end
		end
		for _, unit in ipairs(map_gen.territory_settings and map_gen.territory_settings.units or {}) do
			add(have.entities, unit)
		end
	end
	for _, source in ipairs((M.active_script_sources(raw, script_sources))) do
		if source.kind == "item" then
			give({ { type = "item", name = source.name } }, crafted)
		else
			local sets = { entity = have.entities, tile = have.tiles, fluid = have.fluids }
			add(sets[source.kind], source.name)
		end
	end

	repeat
		changed = false
		local kept = 0
		for index = 1, #rules do
			local rule = rules[index]
			rules[index] = nil
			if not rule() then
				kept = kept + 1
				rules[kept] = rule
			end
		end
	until not changed
	return have
end

-- Messages for the technologies where the way stops.
local function explainer(raw, computed)
	local unlockers = unlockers_of(raw)
	local producers, furnace_categories = {}, {}
	for recipe_name, recipe in pairs(raw.recipe or {}) do
		for _, product in ipairs(recipe.results or {}) do
			if product.name then
				local key = product_key(product)
				producers[key] = producers[key] or {}
				table.insert(producers[key], recipe_name)
			end
		end
	end
	for _, furnace in pairs(raw.furnace or {}) do
		for _, category in ipairs(furnace.crafting_categories or {}) do
			furnace_categories[category] = true
		end
	end

	local function recipe_reason(recipe_name)
		local recipe = raw.recipe[recipe_name]
		for _, ingredient in ipairs(recipe.ingredients or {}) do
			local set = ingredient.type == "fluid" and computed.fluids or computed.items
			if not set[name_of(ingredient)] then
				return "needs " .. name_of(ingredient)
			end
		end
		if recipe.hidden then
			local in_furnace = false
			for _, category in ipairs(categories_of(recipe)) do
				in_furnace = in_furnace or furnace_categories[category] == true
			end
			if not in_furnace then
				return "hidden recipe"
			end
		end
		if not is_open(recipe_name, recipe, unlockers, computed.technologies) then
			local names = unlockers[recipe_name]
			if not names then
				return "locked, no technology unlocks it"
			end
			return "locked, unlocked by " .. table.concat(names, ", ", 1, math.min(3, #names))
		end
		return "no machine for " .. table.concat(categories_of(recipe), "/")
	end

	-- up to three recipes of a missing product, those the player can see first
	local function product_reason(kind, name)
		local recipes = producers[kind .. ":" .. name]
		if not recipes then
			return " has no recipe"
		end
		table.sort(recipes, function(a, b)
			local a_hidden, b_hidden = raw.recipe[a].hidden == true, raw.recipe[b].hidden == true
			if a_hidden ~= b_hidden then
				return b_hidden
			end
			return a < b
		end)
		local details = {}
		for index = 1, math.min(3, #recipes) do
			details[index] = recipes[index] .. " (" .. recipe_reason(recipes[index]) .. ")"
		end
		return "; " .. table.concat(details, ", ")
	end

	return function(technology)
		if technology.hidden then
			return "technology is hidden"
		end
		if technology.enabled == false then
			return "technology is disabled"
		end
		local trigger = technology.research_trigger
		if trigger then
			local text = "research_trigger " .. trigger.type .. " needs "
			if trigger.type == "craft-item" then
				return text .. name_of(trigger.item) .. product_reason("item", name_of(trigger.item))
			elseif trigger.type == "craft-fluid" then
				return text .. name_of(trigger.fluid) .. product_reason("fluid", name_of(trigger.fluid))
			elseif trigger.type == "build-entity" then
				return text .. name_of(trigger.entity)
			end
			local names = {}
			for _, entity in ipairs(list(trigger.entities)) do
				names[#names + 1] = name_of(entity)
			end
			return text .. table.concat(names, " or ")
		end
		if not technology.unit then
			return "has no unit and no research_trigger"
		end
		for _, ingredient in ipairs(technology.unit.ingredients or {}) do
			local pack = name_of(ingredient)
			if not computed.items[pack] then
				return "science pack " .. pack .. product_reason("item", pack)
			end
		end
		return "no accessible lab accepts all science packs"
	end
end

---@param raw table
---@param computed table result of compute()
---@param ends string[] technologies that must be researchable
---@param exceptions table<string, string>|nil technology name -> reason
---@param used table<string, boolean>|nil filled with the exceptions that stopped a message
---@return string[] messages
function M.check(raw, computed, ends, exceptions, used)
	exceptions, used = exceptions or {}, used or {}
	local technologies = raw.technology or {}
	local messages = {}
	local explain = explainer(raw, computed)
	local function report(name, text)
		if exceptions[name] then
			used[name] = true
		else
			messages[#messages + 1] = name .. ": " .. text
		end
	end

	-- A group is one technology, or the technologies of a prerequisite cycle. It is reported when nothing outside of
	-- it is left to research first.
	local function examine(members, member)
		local waits, missing, cycle = false, false, false
		for _, name in ipairs(members) do
			for _, prerequisite in ipairs(technologies[name].prerequisites or {}) do
				if not technologies[prerequisite] then
					missing = true
					report(name, "prerequisite " .. prerequisite .. " does not exist")
				elseif not computed.technologies[prerequisite] then
					if member[prerequisite] then
						cycle = true
					else
						waits = true
					end
				end
			end
		end
		if waits or missing then
			return
		end
		table.sort(members)
		if cycle then
			report(members[1], "prerequisite cycle without a way in: " .. table.concat(members, ", "))
		else
			report(members[1], explain(technologies[members[1]]))
		end
	end

	-- Tarjan's strongly connected components over the technologies that were not reached
	local order, low, stack, on_stack, visited = {}, {}, {}, {}, 0
	local function visit(name)
		visited = visited + 1
		order[name], low[name] = visited, visited
		stack[#stack + 1], on_stack[name] = name, true
		for _, prerequisite in ipairs(technologies[name].prerequisites or {}) do
			if technologies[prerequisite] and not computed.technologies[prerequisite] then
				if not order[prerequisite] then
					visit(prerequisite)
					low[name] = math.min(low[name], low[prerequisite])
				elseif on_stack[prerequisite] then
					low[name] = math.min(low[name], order[prerequisite])
				end
			end
		end
		if low[name] == order[name] then
			local members, member = {}, {}
			repeat
				local top = table.remove(stack)
				on_stack[top] = nil
				members[#members + 1], member[top] = top, true
			until top == name
			examine(members, member)
		end
	end
	for _, name in ipairs(ends) do
		if not technologies[name] then
			report(name, "end technology does not exist")
		elseif not computed.technologies[name] and not order[name] then
			visit(name)
		end
	end
	table.sort(messages)
	return messages
end

return M
