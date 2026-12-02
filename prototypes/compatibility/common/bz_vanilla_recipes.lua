local M = {}

local temporary_asteroid_results = {}

local function note(message)
	if log then
		log("razi-protocol: bz: " .. message)
	end
end

local function raw_data()
	return data and data.raw or {}
end

local function has_mod(name)
	return mods and mods[name] ~= nil
end

local function recipe_has_item(recipe_parts, name, amount)
	return type(recipe_parts) == "table" and recipe_parts.type == "item"
		and recipe_parts.name == name and recipe_parts.amount == amount
end

local function restore_asteroid_results(recipes)
	for name, results in pairs(temporary_asteroid_results) do
		local recipe = recipes[name]
		if recipe then
			recipe.results = results
			note(name .. " results restored after Crushing Industry")
		end
		temporary_asteroid_results[name] = nil
	end
end

local function restore_kr_quartz_unlock(raw)
	if not (has_mod("bzsilicon") and has_mod("Krastorio2")) then
		return
	end

	local recipes = raw.recipe or {}
	local technology = (raw.technology or {})["kr-silicon-processing"]
	if not (recipes["kr-quartz"] and technology) then
		return
	end

	for _, effect in pairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == "kr-quartz" then
			return
		end
	end

	technology.effects = technology.effects or {}
	table.insert(technology.effects, { type = "unlock-recipe", recipe = "kr-quartz" })
	note("kr-quartz unlock restored to kr-silicon-processing")
end

local function recipe_produces(recipe, item_name)
	if type(recipe) ~= "table" then
		return false
	end
	for _, ingredient in pairs(recipe.ingredients or {}) do
		if type(ingredient) == "table" and type(ingredient.name) == "string"
			and (ingredient.name == "jellyskin" or ingredient.name:match("^jellyskin%-")) then
			return false
		end
	end
	if recipe.result == item_name then
		return true
	end
	for _, result in pairs(recipe.results or {}) do
		if type(result) == "table" and result.name == item_name then
			return true
		end
	end
	return false
end

function M.enabled()
	local startup = settings and settings.startup
	local setting = startup and startup["bz-tabula-rasa"]
	return setting ~= nil and setting.value == true
end

function M.data()
	if not M.enabled() then
		return
	end

	local raw = raw_data()
	local recipes = raw.recipe or {}
	-- BZ's bztin/data-util.lua marks recipes it changes with prepare_redo_recycling, then util.redo_recycling
	-- rebuilds their recycling recipes in data-updates.lua and data-final-fixes.lua. Mark these BZ recipes here
	-- because the flag skips BZ's edits and therefore skips its own mark. graphite-synthesis is marked instead
	-- of graphite because PlanetAthos's graphite recipe has auto_recycle = false.
	for _, entry in ipairs({
		"graphite-synthesis",
		"silica",
		"tin-plate",
	}) do
		local recipe = recipes[entry]
		---@diagnostic disable-next-line: undefined-field
		if recipe and recipe.redo_recycling ~= true then
			---@diagnostic disable-next-line: inject-field
			recipe.redo_recycling = true
			note(entry .. " is marked for the recycling rebuild of BZ")
		end
	end

	if has_mod("bzlead") and has_mod("crushing-industry") and has_mod("space-age") then
		for _, name in ipairs({ "metallic-asteroid-crushing", "advanced-metallic-asteroid-crushing" }) do
			local recipe = recipes[name]
			if recipe and type(recipe.results) == "table" and temporary_asteroid_results[name] == nil then
				local original_results = table.deepcopy(recipe.results)
				local changed = false
				for _, result in pairs(recipe.results) do
					if type(result) == "table" and result.name == "iron-ore" then
						result.name = "lead-ore"
						changed = true
					end
				end
				if changed then
					temporary_asteroid_results[name] = original_results
					note(name .. " temporarily uses lead-ore for Crushing Industry")
				end
			end
		end
	end

	if not (has_mod("bzsilicon") and has_mod("Krastorio2")) then
		return
	end

	local silicon = recipes["kr-silicon"]
	local ingredients = silicon and silicon.ingredients
	local results = silicon and silicon.results
	if not (silicon and raw.item and raw.item["kr-quartz"] and raw.item["kr-silicon"]
		and silicon.energy_required == 14.4 and type(ingredients) == "table" and #ingredients == 2
		and recipe_has_item(ingredients[1], "silica", 18) and recipe_has_item(ingredients[2], "kr-coke", 1)
		and type(results) == "table" and #results == 1 and recipe_has_item(results[1], "kr-silicon", 3)) then
		return
	end

	silicon.ingredients = { { type = "item", name = "kr-quartz", amount = 18 } }
	silicon.results = { { type = "item", name = "kr-silicon", amount = 9 } }
	silicon.energy_required = 16
	note("kr-silicon restored to the Krastorio 2 recipe")
end

function M.data_updates()
	if not M.enabled() then
		return
	end

	local raw = raw_data()
	restore_asteroid_results(raw.recipe or {})
	restore_kr_quartz_unlock(raw)
end

function M.data_final_fixes()
	if not M.enabled() then
		return
	end

	local raw = raw_data()
	for _, recipe in pairs(raw.recipe or {}) do
		if recipe_produces(recipe, "jellyskin") then
			return
		end
	end

	local jellyskin = (raw.item or {}).jellyskin
	if jellyskin and jellyskin.hidden ~= true then
		jellyskin.hidden = true
		note("jellyskin hidden: no recipe produces it")
	end

	local recipe = (raw.recipe or {})["jellyskin-processing"]
	if recipe and raw.technology then
		local hide_recipes = require("prototypes.balance.common.hide_recipes")
		hide_recipes.hide({ "jellyskin-processing" }, function(name)
			return "razi-protocol: bz: " .. name .. " hidden: jellyskin has no producer"
		end)
	end
end

return M
