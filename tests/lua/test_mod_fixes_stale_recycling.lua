---@diagnostic disable: missing-fields
-- Recycling recipes that kept the ingredients of an older version of their recipe
-- (prototypes/fixes/common/stale_recycling.lua), on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_mod_fixes_stale_recycling.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local function item(name, amount)
	return {type = "item", name = name, amount = amount}
end

-- The recycler of the game, reduced to a quarter of every solid ingredient per item made.
package.preload["__recycler__.recycling"] = function()
	local recycler = {}
	function recycler.generate_recycling_recipe(recipe)
		if recipe.auto_recycle == false then
			return
		end
		local product = recipe.results[1]
		local results = {}
		for _, ingredient in pairs(recipe.ingredients) do
			if ingredient.type == "item" then
				local share = ingredient.amount / 4 / product.amount
				results[#results + 1] = {type = "item", name = ingredient.name, amount = math.floor(share),
					extra_count_fraction = share % 1}
			end
		end
		local name = product.name .. "-recycling"
		_G.data.raw.recipe[name] = {type = "recipe", name = name, categories = {"recycling"}, hidden = true,
			ingredients = {item(product.name, 1)}, results = results, energy_required = 1}
		---@type any
		local effects = _G.data.raw.technology.recycling.effects
		table.insert(effects, {type = "unlock-recipe", recipe = name, hidden = true})
	end

	return recycler
end

---@return any
local function fresh()
	logs = {}
	local raw = {recipe = {}, technology = {recycling = {effects = {}}}}
	rawset(_G, "data", {raw = raw})

	return raw
end

local function add(raw, name, ingredients, count)
	raw.recipe[name] = {type = "recipe", name = name, ingredients = ingredients, results = {item(name, count or 1)}}
	require("__recycler__.recycling").generate_recycling_recipe(raw.recipe[name])
end

local function returns(raw, name)
	local list = {}
	for _, product in ipairs(raw.recipe[name .. "-recycling"].results) do
		list[#list + 1] = product.name .. "=" .. (product.amount or 0) + (product.extra_count_fraction or 0)
	end

	return table.concat(list, " ")
end

local stale_recycling = require("prototypes.fixes.common.stale_recycling")

-- the recipe changed after the recycler had read it
local raw = fresh()
add(raw, "hyper-inserter", {item("uranium-fuel-cell", 3), item("gold-plate", 10)})
raw.recipe["hyper-inserter-recycling"].enabled = true
raw.recipe["hyper-inserter"].ingredients = {item("gold-plate", 10), item("kr-ai-core", 1),
	{type = "fluid", name = "lubricant", amount = 5}}
-- two of a kind from one splitter
add(raw, "lane-splitter", {item("iron-plate", 5)}, 2)
raw.recipe["lane-splitter"].ingredients = {item("splitter", 1)}
-- the recipe came after the recycler, the item returned only itself
add(raw, "electrochemical-research-data", {item("platinum-plate", 1), item("sulfur", 2)})
raw.recipe["electrochemical-research-data-recycling"].results = {{type = "item", name = "electrochemical-research-data",
	amount = 1, independent_probability = 0.25}}
raw.recipe["electrochemical-research-data-recycling"].ingredients[1].ignored_by_stats = 1
stale_recycling.data_final_fixes()
check(returns(raw, "hyper-inserter") == "gold-plate=2.5 kr-ai-core=0.25", "The hyper inserter kept its old recycling")
check(raw.recipe["hyper-inserter-recycling"].enabled == true, "The recycling recipe is no longer the same prototype")
check(returns(raw, "lane-splitter") == "splitter=0.125", "The lane splitter kept its old recycling")
check(returns(raw, "electrochemical-research-data") == "platinum-plate=0.25 sulfur=0.5", "The data still returns itself")
check(raw.recipe["electrochemical-research-data-recycling"].ingredients[1].ignored_by_stats == nil,
	"Production statistics miss the recycled data")
check(#raw.technology.recycling.effects == 3, "The unlocks of the recycling technology changed")
check(#logs == 3, "Expected one line for each rebuilt recipe")
stale_recycling.data_final_fixes()
check(#logs == 3, "The second run changed something")

-- Every item named by the late pass has one recycling recipe that can be stale.
local listed = {
	"speed-module-4-S", "efficiency-module-4-S", "productivity-module-4-S", "quality-module-4-S",
	"gold-railgun-turret", "gold-heat-pipe", "hyper-inserter", "artillery-shell-with-phosphorus",
	"planetaris-hyper-underground-belt", "kr-advanced-chemical-plant", "electrochemical-plant",
	"wood-lane-splitter", "lane-splitter", "fast-lane-splitter", "express-lane-splitter",
	"turbo-lane-splitter", "kr-superior-lane-splitter", "space-beryllium-lane-splitter",
	"foliax-glass-bottle", "foliax-research-bottle", "lamp-post", "heavy-gun-turret",
	"electrochemical-research-data", "galvanization-research-data", "deadlock-large-lamp",
	"deadlock-floor-lamp", "deadlock-copper-lamp", "deadlock-electric-copper-lamp",
	"ei-burner-quarry", "ei-electric-quarry", "ei-fast-loader", "ei-express-loader", "ei-fueler",
	"ei-quantum-age-tech", "ei-superior-data", "fu_ki_core",
}
raw = fresh()
for _, name in ipairs(listed) do
	add(raw, name, {item("old-" .. name, 4)})
	raw.recipe[name].ingredients = {item("current-" .. name, 8)}
end
stale_recycling.data_final_fixes()
for _, name in ipairs(listed) do
	check(returns(raw, name) == "current-" .. name .. "=2", name .. " was missing from the stale recycling pass")
end
check(#logs == #listed, "Every listed stale recipe must be rebuilt once")

-- the same items in other amounts are a decision of the author, and items outside the list are not looked at
raw = fresh()
add(raw, "gold-heat-pipe", {item("gold-plate", 10)})
raw.recipe["gold-heat-pipe-recycling"].results = {{type = "item", name = "gold-plate", amount = 1}}
add(raw, "stone-brick", {item("stone", 2)})
raw.recipe["stone-brick-recycling"].results = {{type = "item", name = "sand", amount = 1}}
stale_recycling.data_final_fixes()
check(returns(raw, "gold-heat-pipe") == "gold-plate=1", "Amounts of an author were overwritten")
check(returns(raw, "stone-brick") == "sand=1", "Hand-written recycling was overwritten")
check(#logs == 0, "Something was logged without a change")

-- opt-outs, missing recipes and missing recycling recipes
raw = fresh()
add(raw, "lamp-post", {item("small-lamp", 5)})
raw.recipe["lamp-post"].ingredients = {item("kr-glass", 5)}
raw.recipe["lamp-post"].auto_recycle = false
add(raw, "hyper-inserter", {item("gold-plate", 10)})
raw.recipe["hyper-inserter-recycling"] = nil
stale_recycling.data_final_fixes()
check(returns(raw, "lamp-post") == "small-lamp=1.25", "A recipe that opts out of recycling was read")
check(raw.recipe["hyper-inserter-recycling"] == nil and #logs == 0, "A missing recycling recipe was created")
rawset(_G, "data", {raw = {}})
stale_recycling.data_final_fixes()

print("mod fixes (stale recycling): ok")
