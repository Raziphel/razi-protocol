---@diagnostic disable: lowercase-global, missing-fields, param-type-mismatch, need-check-nil
-- Checks that the powered iridescent AAI loader takes the normal recipe of IridescentIndustry instead of the expensive
-- one, and that its recycling recipe is rebuilt from it. Run from the mod root: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local module_name = "prototypes.balance.IridescentIndustry.loader_recipe"

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function deep_copy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = deep_copy(item)
	end
	return copy
end

local function expensive_recipe()
	return {
		name = "aai-iridescent-loader",
		energy_required = 10,
		ingredients = {
			{ type = "item", name = "s6x-iridescent-transport-belt", amount = 1 },
			{ type = "item", name = "mythril-plate", amount = 300 },
			{ type = "item", name = "prismite-crystal", amount = 50 },
			{ type = "fluid", name = "liquid-prism-r", amount = 200 },
			{ type = "fluid", name = "liquid-prism-g", amount = 200 },
			{ type = "fluid", name = "liquid-prism-b", amount = 200 },
		},
	}
end

-- The recycler returns a quarter of each item ingredient; it overwrites the recycling recipe and appends an unlock.
package.preload["__recycler__.recycling"] = function()
	return {
		generate_recycling_recipe = function(recipe)
			local results = {}
			for _, ingredient in ipairs(recipe.ingredients) do
				if ingredient.type == "item" then
					results[#results + 1] = { type = "item", name = ingredient.name, amount = ingredient.amount / 4 }
				end
			end
			data.raw.recipe[recipe.name .. "-recycling"] = { name = recipe.name .. "-recycling", results = results,
				energy_required = recipe.energy_required / 16 }
			table.insert(data.raw.technology.recycling.effects, { type = "unlock-recipe", recipe = recipe.name .. "-recycling" })
		end,
	}
end

local function run(options)
	options = options or {}
	local recipe = options.recipe or expensive_recipe()
	local loader = {}
	if not options.no_energy_source then
		loader.energy_source = options.energy_source or { type = "electric" }
	end
	local recycling = { name = "aai-iridescent-loader-recycling", hidden = true, enabled = true,
		results = { { type = "item", name = "mythril-plate", amount = 75 } } }
	local logs = {}
	rawset(_G, "data", { raw = {
		["loader-1x1"] = { ["aai-iridescent-loader"] = loader },
		recipe = { ["aai-iridescent-loader"] = recipe, ["aai-iridescent-loader-recycling"] = recycling },
		technology = { recycling = { effects = { { type = "unlock-recipe", recipe = "other" } } } },
	} })
	rawset(_G, "mods", options.no_mod and {} or { IridescentIndustry = "1.1.10", ["aai-loaders"] = "0.3.0" })
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	rawset(table, "deepcopy", deep_copy)
	package.loaded[module_name] = nil
	require(module_name).data_final_fixes()
	return data.raw, logs
end

local raw, logs = run()
local recipe = raw.recipe["aai-iridescent-loader"]
local amounts = {}
for _, ingredient in ipairs(recipe.ingredients) do
	amounts[ingredient.name] = ingredient.amount
end
check(amounts["mythril-plate"] == 60 and amounts["prismite-crystal"] == 5 and amounts["liquid-prism-r"] == 20
	and amounts["s6x-iridescent-transport-belt"] == 1 and recipe.energy_required == 2,
	"the powered loader takes the normal recipe")
local recycling = raw.recipe["aai-iridescent-loader-recycling"]
check(recycling.hidden and recycling.enabled, "the recycling recipe keeps its own flags")
local returned
for _, result in ipairs(recycling.results) do
	if result.name == "mythril-plate" then
		returned = result.amount
	end
end
check(returned == 15, "recycling returns a quarter of the normal mythril, not of the expensive one")
check(#raw.technology.recycling.effects == 1, "the generator's extra unlock is taken out")
check(#logs == 2, "both changes are logged")

-- Unchanged: a loader without power, a different recipe, or without the mods.
raw = run({ energy_source = { type = "void" } })
check(raw.recipe["aai-iridescent-loader"].ingredients[2].amount == 300, "a loader without power keeps its recipe")
raw, logs = run({ no_energy_source = true })
check(raw.recipe["aai-iridescent-loader"].ingredients[2].amount == 300
	and raw.recipe["aai-iridescent-loader"].energy_required == 10 and #logs == 0,
	"a loader without an energy source keeps its recipe")
local other = expensive_recipe()
other.ingredients[2].amount = 299
raw, logs = run({ recipe = other })
check(raw.recipe["aai-iridescent-loader"].ingredients[2].amount == 299 and #logs == 1, "another recipe stays")
raw = run({ no_mod = true })
check(raw.recipe["aai-iridescent-loader"].ingredients[2].amount == 300, "without the mods nothing changes")

print("test_balance_iridescent_loader: ok")
