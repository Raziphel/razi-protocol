local recycling_sources = {}

-- The recycler mod (part of the game since 2.1) builds "<item>-recycling" from every recipe in data-updates.lua
-- (recycler/data-updates.lua:4-6), and Krastorio2 2.1.4 runs the same generator over every recipe once more in
-- its data-final-fixes (prototypes/compatibility/recycler-final-fixes.lua:9-11). An item with several recipes can
-- keep recycling from whichever recipe is processed last. Foundry casting is one case; BZ Carbon adds nanotube
-- recipes for low-density structures (bzcarbon/nanotubes-final.lua:5-8, carbon-util.lua:43-45), and BZ Titanium
-- adds titanium-in-foundry (bztitanium/titanium-recipe.lua:145-163).
--
-- For an item X, the recipe named X and another recipe must each make only X as an item and allow recycling
-- (auto_recycle is not false); their categories do not matter. Rebuild X-recycling only when its results match
-- what the recycler builds from another recipe, and differ from what it builds from recipe X. This leaves a
-- hand-written recycling recipe alone unless it exactly matches an alternative recipe (Cerys 4.25.0 forces the
-- vanilla values for pipes, copper cable, concrete and others: compat/static-recycling.lua:4).
-- Then X-recycling gets the values that the recycler's own generate_recycling_recipe computes for recipe X, so
-- amounts and fractions are the vanilla ones. Only what depends on the reversed recipe is copied (results,
-- energy_required, crafting_machine_tint, subgroup). The rest of the current recipe stays: the enabled = true
-- that moon-eneas sets on every recycling recipe (prototypes/patches/tech.lua:29-33), the hidden flag, the
-- allowed_module_categories that other mods append.
-- Every call of the generator also appends an unlock-recipe effect to the recycling technology
-- (recycling.lua:196). The technology has one for each recipe that the recycler turned into X-recycling already
-- (two for each of these items), so the new one repeats them and is taken out again: the effects stay as they were.

-- The item that a recipe makes; nil when it makes none or several different ones. The recycler names its recipe
-- after this item (and builds none for several), so it also tells which recycling recipe a call overwrites.
local function sole_item(recipe)
	local item_name

	for _, product in pairs(recipe.results or {}) do
		if product.type == "item" then
			if item_name and product.name ~= item_name then
				return nil
			end
			item_name = product.name
		end
	end

	return item_name
end

-- What a recipe returns, order-insensitive; %.9g hides float noise. Probabilities and ranges count too, so a
-- hand-written recycling recipe that only shares the amounts of a generated one is not taken for it.
local function results_key(recipe)
	local keys = {}

	for _, product in pairs(recipe.results or {}) do
		keys[#keys + 1] = string.format("%s:%s:%.9g:%.9g:%.9g:%.9g:%.9g:%.9g", product.type or "item", product.name,
			product.amount or 0, product.extra_count_fraction or 0, product.probability or 1,
			product.independent_probability or 1, product.amount_min or 0, product.amount_max or 0)
	end
	table.sort(keys)

	return table.concat(keys, "|")
end

local function unlocks_recipe(effects, recipe_name)
	for _, effect in pairs(effects) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
			return true
		end
	end

	return false
end

-- The recycling recipe that the recycler builds from `recipe`; nil when it builds none (an opt-out, a random
-- amount, ...). The call overwrites data.raw.recipe[recycling_name], which is put back here; the unlock that it
-- appends to the recycling technology is left to the caller. The call must build recycling_name or nothing, or it
-- overwrites another recycling recipe: the sole_item of `recipe` must be the item behind recycling_name.
local function built_from(recycling, recipe, recycling_name)
	local recipes = data.raw.recipe
	local current = recipes[recycling_name]

	recycling.generate_recycling_recipe(recipe)
	local generated = recipes[recycling_name]
	recipes[recycling_name] = current

	if generated ~= current then
		return generated
	end

	return nil
end

-- The other recipe that the recycler turns into a recycling recipe with exactly these results (a results_key);
-- nil when none does.
local function matching_source(recycling, source_names, recycling_name, key)
	for _, source_name in ipairs(source_names) do
		local generated = built_from(recycling, data.raw.recipe[source_name], recycling_name)

		if generated and results_key(generated) == key then
			return source_name
		end
	end

	return nil
end

-- Rebuilds X-recycling from recipe X when reason(wanted, current_key) says what is wrong with the current one.
local function rebuild(recycling, item_name, reason)
	local recipes = data.raw.recipe
	local recycling_name = item_name .. "-recycling"
	local current = recipes[recycling_name]
	if not current then
		return
	end

	local technology = data.raw.technology and data.raw.technology.recycling
	local effects = technology and technology.effects
	local effect_count = effects and #effects or 0

	local wanted = built_from(recycling, recipes[item_name], recycling_name)
	local current_key = results_key(current)
	local why
	if wanted and results_key(wanted) ~= current_key then
		why = reason(wanted, current_key)
	end

	-- The unlocks land in the effects table that the recycler captured when its module was loaded. That is this
	-- one unless a mod replaced the list since; then this one was not touched.
	local appended = false
	if effects then
		for index = #effects, effect_count + 1, -1 do
			effects[index] = nil
			appended = true
		end
	end

	-- Nothing to rebuild from (several item results, a random amount, ...), the same results, or a recycling
	-- recipe that no other recipe made: keep the current recipe.
	if not (wanted and why) then
		return
	end

	-- An item that only returned itself has ignored_by_stats on its input: production statistics would miss the item.
	for _, ingredient in pairs(current.ingredients or {}) do
		ingredient.ignored_by_stats = nil
	end
	current.results = wanted.results
	current.energy_required = wanted.energy_required
	current.crafting_machine_tint = wanted.crafting_machine_tint
	current.subgroup = wanted.subgroup

	-- The unlock went astray and the technology has none for this recipe: it must not stay without one.
	if effects and not appended and not unlocks_recipe(effects, recycling_name) then
		table.insert(effects, { type = "unlock-recipe", recipe = recycling_name, hidden = true })
	end

	log("razi-protocol: " .. recycling_name .. " rebuilt from recipe " .. item_name .. " (" .. why .. ")")
end

-- For prototypes/fixes/common/stale_recycling.lua: the same rebuild for an item whose recipe changed after the
-- recycler had read it. It happens only when the current recipe returns another set of items than recipe X takes.
function recycling_sources.rebuild_outdated(item_name)
	local recipes = data.raw.recipe or {}
	local recipe = recipes[item_name]
	local recycling_name = item_name .. "-recycling"
	if not (recipe and recipes[recycling_name] and recipe.auto_recycle ~= false and sole_item(recipe) == item_name) then
		return
	end

	local function names(products)
		local list = {}
		for _, product in pairs(products or {}) do
			list[#list + 1] = product.name
		end
		table.sort(list)

		return table.concat(list, ", ")
	end

	rebuild(require("__recycler__.recycling"), item_name, function(wanted)
		local returned = names(recipes[recycling_name].results)

		return returned ~= names(wanted.results) and "returned " .. returned or nil
	end)
end

function recycling_sources.data_final_fixes()
	local recipes = data.raw.recipe or {}

	-- Only items with at least one other recipe can have lost their recycling recipe to it.
	local sources = {}
	for recipe_name, recipe in pairs(recipes) do
		local item_name = sole_item(recipe)

		-- Krastorio 2 balances Rabbasca's explosives recycler only on Closed and Strict loops.
		if item_name and item_name ~= "explosives" and item_name ~= recipe_name and recipe.auto_recycle ~= false then
			sources[item_name] = sources[item_name] or {}
			table.insert(sources[item_name], recipe_name)
		end
	end

	local item_names = {}
	for item_name in pairs(sources) do
		item_names[#item_names + 1] = item_name
	end
	table.sort(item_names)

	local recycling
	for _, item_name in ipairs(item_names) do
		local recipe = recipes[item_name]

		if recipe and sole_item(recipe) == item_name
			and recipe.auto_recycle ~= false and recipes[item_name .. "-recycling"] then
			table.sort(sources[item_name])
			-- Loaded only now: the library needs the recycler mod, and most sets have no such item.
			recycling = recycling or require("__recycler__.recycling")
			local library = recycling
			rebuild(library, item_name, function(_, current_key)
				local source_name = matching_source(library, sources[item_name], item_name .. "-recycling", current_key)

				return source_name and "was built from " .. source_name or nil
			end)
		end
	end
end

return recycling_sources
