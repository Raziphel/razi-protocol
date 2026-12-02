local thrower_hidden_base = {}

-- RenaiTransportation makes a thrower of every inserter that places from an item (data-final-fixes.lua:937-960 of
-- 2.3.5, with its startup setting RTModdedThrowers, on by default): the item "RTThrower-<item>-Item", the entity
-- "RTThrower-<inserter>" and the recipe "RTThrower-<inserter>-Recipe", which takes the inserter item and 4 copper
-- cables and is unlocked by RTThrowerTime (MakeThrowerVariant, :439-630). It does not ask whether the inserter can be
-- made. Tenebris Prime copies every inserter as bioluminescent-<name>; razi hides the items of the copies nothing makes
-- (tenebris-prime/bioluminescent_copies.lua, point 6), but their throwers stayed in the item pickers.
--
-- A thrower whose inserter item is hidden or made by no visible recipe (recycling and the thrower recipes do not count),
-- or whose own recipe is hidden, cannot be had: its recipe is hidden and leaves RTThrowerTime, its item is hidden and
-- its entity leaves Factoriopedia. Built throwers keep working. As with the copies, the game needs a visible item for
-- the target of a next_upgrade, so such a thrower and whatever upgraded into it lose that next_upgrade.
-- RTModdedThrowers stays as the player set it: with it off, Renai would not make the modded throwers at all and
-- built ones would vanish from saves. Runs after bioluminescent_copies.
--
-- razi also keeps only the throwers of the inserters in `kept` of prototypes/ui/renai_throwers.lua (its choice, not a
-- mistake of Renai); the others are hidden the same way.

local kept = require("prototypes.ui.renai_throwers").kept

local THROWER_RECIPE = "^RTThrower%-(.+)%-Recipe$"
local ITEM_TYPES = { "item", "item-with-entity-data" }

---Tells whether a recipe is a recycling recipe.
---@param recipe table Recipe prototype.
---@return boolean is_recycling True when one of its categories is "recycling".
local function is_recycling(recipe)
	if recipe.category == "recycling" then
		return true
	end
	for _, category in pairs(recipe.categories or {}) do
		if category == "recycling" then
			return true
		end
	end
	return false
end

---Items that a visible recipe makes, other than recycling and the thrower recipes themselves.
---@param recipes table<string, table> data.raw.recipe.
---@return table<string, boolean> made Item names.
local function obtainable_items(recipes)
	local made = {}
	for name, recipe in pairs(recipes) do
		if not recipe.hidden and not name:match(THROWER_RECIPE) and not is_recycling(recipe) then
			for _, product in pairs(recipe.results or {}) do
				if product.type == "item" and product.name then
					made[product.name] = true
				end
			end
		end
	end
	return made
end

---The inserter item a thrower recipe takes, while the recipe still has the shape Renai gives it.
---@param recipe table Thrower recipe.
---@return string|nil item_name Its first item ingredient.
local function inserter_item(recipe)
	local first = recipe.ingredients and recipe.ingredients[1]
	if not (first and first.type == "item" and first.name) then
		return nil
	end
	return first.name
end

---Finds an item prototype by name among the item types a thrower or an inserter uses.
---@param name string Item name.
---@return table|nil item The item prototype.
local function find_item(name)
	for _, item_type in ipairs(ITEM_TYPES) do
		local item = data.raw[item_type] and data.raw[item_type][name]
		if item then
			return item
		end
	end
	return nil
end

---Why a thrower is hidden, or nil when it stays.
---@param recipe table Thrower recipe.
---@param made table<string, boolean> Items made by visible recipes.
---@param inserter string Name of the inserter the thrower was made from.
---@return string|nil reason
local function reason_to_hide(recipe, made, inserter)
	local base_name = inserter_item(recipe)
	if not base_name then
		return nil
	end
	local base = find_item(base_name)
	if base and base.hidden then
		return "its inserter " .. base_name .. " is hidden"
	end
	if recipe.hidden then
		return "its recipe is hidden"
	end
	if not made[base_name] then
		return "no recipe makes " .. base_name
	end
	if not kept[inserter] then
		return "razi keeps only the throwers of the base inserters"
	end
	return nil
end

function thrower_hidden_base.data_final_fixes()
	if not mods["RenaiTransportation"] then
		return
	end

	local recipes = data.raw.recipe or {}
	local made = obtainable_items(recipes)
	local hidden_recipes = {}
	local hidden_items = {}
	local count = 0

	-- each thrower recipe of Renai, with its item and entity
	for name, recipe in pairs(recipes) do
		local inserter = name:match(THROWER_RECIPE)
		local reason = inserter and reason_to_hide(recipe, made, inserter)
		local products = recipe.results or {}
		local product_name = products[1] and products[1].name
		local thrower_item = reason and type(product_name) == "string" and find_item(tostring(product_name)) or nil
		if thrower_item and thrower_item.hidden ~= true then
			recipe.hidden = true
			recipe.enabled = false
			hidden_recipes[name] = true
			thrower_item.hidden = true
			thrower_item.hidden_in_factoriopedia = true
			hidden_items[thrower_item.name] = true
			local entity = data.raw.inserter and data.raw.inserter["RTThrower-" .. inserter]
			if entity then
				entity.hidden_in_factoriopedia = true
				hidden_items[entity.name] = true
			end
			count = count + 1
			log("razi-protocol: " .. thrower_item.name .. " is hidden, " .. reason)
		end
	end
	if count == 0 then
		return
	end

	-- the hidden throwers leave the research that unlocked them
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and effect.type == "unlock-recipe" and hidden_recipes[effect.recipe] then
				table.remove(effects, index)
			end
		end
	end

	-- no upgrade from or into a hidden thrower: the game needs a visible item for the target
	for type_name, entries in pairs(data.raw) do
		for entity_name, prototype in pairs(entries) do
			if type(prototype) == "table" and prototype.next_upgrade
				and (hidden_items[prototype.next_upgrade] or (type_name == "inserter" and hidden_items[entity_name])) then
				log("razi-protocol: " .. type_name .. "/" .. entity_name .. " no longer upgrades to " .. prototype.next_upgrade)
				prototype.next_upgrade = nil
			end
		end
	end
	log("razi-protocol: " .. count .. " Renai throwers are hidden")
end

return thrower_hidden_base
