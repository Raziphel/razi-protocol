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
---@return boolean
local function accepted(exceptions, name)
	return exceptions ~= nil and exceptions[name] ~= nil
end

-- K2. The recycler builds X-recycling from the first recipe it finds for X. When a mod adds another recipe for X
-- (an alternative, a compatibility recipe), X-recycling may return that recipe's ingredients instead of X's own.
---@param raw table
---@param exceptions table<string, string>|nil item names
---@param problems string[]
function M.recycling(raw, exceptions, problems)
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
		if own and items[item] and not accepted(exceptions, item) then
			local returned = item_set(recipe.results)
			if returned ~= item and returned ~= item_set(own.ingredients) then
				local sources = producers[item] or {}
				table.sort(sources)
				for _, source in ipairs(sources) do
					if source ~= item and item_set(recipes[source].ingredients) == returned then
						problems[#problems + 1] = name .. " returns the ingredients of recipe " .. source
							.. ", not of recipe " .. item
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

-- K3. Rabbasca and Tenebris copy machines in their data stage; razi changes the originals later, and the copies keep
-- the old lists. Bioluminescent copies need pressure on purpose, so only their lists are compared.
local copy_rules = {
	{ prefix = "harene-infused-", fields = { crafting_categories = lost_names, inputs = lost_names,
		surface_conditions = lost_conditions } },
	{ prefix = "bioluminescent-", fields = { crafting_categories = lost_names, inputs = lost_names } },
}

---@param raw table
---@param exceptions table<string, string>|nil "<copy name>.<field>"
---@param problems string[]
function M.copies(raw, exceptions, problems)
	local skipped = { recipe = true, technology = true }
	for _, item_type in ipairs(item_types) do
		skipped[item_type] = true
	end
	for type_name, prototypes in pairs(raw) do
		if type(prototypes) == "table" and not skipped[type_name] then
			for _, rule in ipairs(copy_rules) do
				for name, copy in pairs(prototypes) do
					local original = string.sub(name, 1, #rule.prefix) == rule.prefix
						and prototypes[string.sub(name, #rule.prefix + 1)]
					if type(original) == "table" and type(copy) == "table" then
						for field, compare in pairs(rule.fields) do
							local difference = compare(copy[field], original[field])
							if difference and not accepted(exceptions, name .. "." .. field) then
								problems[#problems + 1] = type_name .. " " .. name .. " has another " .. field .. " than "
									.. string.sub(name, #rule.prefix + 1) .. ": " .. difference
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
function M.unobtainable(raw, exceptions, problems)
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
		if not tools[item.type] and not item.hidden and not item.parameter and not sources[name] and not accepted(exceptions, name) then
			problems[#problems + 1] = "item " .. name .. " is visible, but nothing the player unlocks makes it"
		end
	end
end

---@param raw table
---@param exceptions table
---@param active_mods table `mods` of the data stage
---@return string[]
function M.check(raw, exceptions, active_mods)
	local problems = {}
	M.recycling(raw, exceptions.recycling, problems)
	M.copies(raw, exceptions.copies, problems)
	if active_mods["nuclear-steps"] then
		M.space_train_tiles(raw, problems)
	end
	M.unobtainable(raw, exceptions.unobtainable, problems)
	table.sort(problems)
	return problems
end

return M
