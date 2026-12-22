-- Common K2SO nitrogen and nitric acid must be selectable in Factoriopedia after Paracelsin's fluids are restored.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

rawset(_G, "mods", {
	Paracelsin = "1.13.2",
	["paracelsin-krastorio-compatibility-plus"] = "1.2.1",
	["nulls-k2so-tweaks"] = "2.3.2",
})
rawset(_G, "defines", {prototypes = {item = {item = 1}}})
rawset(_G, "log", function() end)
rawset(_G, "data", {raw = {
	fluid = {
		nitrogen = {name = "nitrogen", hidden = true, hidden_in_factoriopedia = true},
		["kr-nitrogen"] = {name = "kr-nitrogen"},
		["nitric-acid"] = {name = "nitric-acid", hidden = true, hidden_in_factoriopedia = true},
		["kr-nitric-acid"] = {name = "kr-nitric-acid"},
	},
	item = {
		["kr-rifle-magazine"] = {name = "kr-rifle-magazine"},
		["firearm-magazine"] = {name = "firearm-magazine"},
	},
	recipe = {
		["kr-nitrogen-use"] = {ingredients = {{type = "fluid", name = "kr-nitrogen"}}, results = {}},
		["kr-acid-use"] = {ingredients = {{type = "fluid", name = "kr-nitric-acid"}}, results = {}},
	},
}})

local compat = require("prototypes.fixes.common.k2so_tweaks")
compat.data_final_fixes()

local nitrogen_ingredient = data.raw.recipe["kr-nitrogen-use"].ingredients
	and data.raw.recipe["kr-nitrogen-use"].ingredients[1]
local acid_ingredient = data.raw.recipe["kr-acid-use"].ingredients
	and data.raw.recipe["kr-acid-use"].ingredients[1]
check(nitrogen_ingredient and nitrogen_ingredient.name == "nitrogen", "K2 nitrogen references are restored")
check(acid_ingredient and acid_ingredient.name == "nitric-acid", "K2 nitric acid references are restored")
for _, name in ipairs({"nitrogen", "nitric-acid"}) do
	local common = data.raw.fluid[name]
	local k2 = data.raw.fluid["kr-" .. name]
	check(common.hidden == nil and common.hidden_in_factoriopedia == false, name .. " is visible in Factoriopedia")
	check(k2.hidden, "unused K2 fluid " .. name .. " stays hidden")
end

rawset(_G, "data", {raw = {
	fluid = {
		nitrogen = {name = "nitrogen"},
		["kr-nitrogen"] = {name = "kr-nitrogen"},
		["nitric-acid"] = {name = "nitric-acid"},
		["kr-nitric-acid"] = {name = "kr-nitric-acid"},
	},
	recipe = {
		mix = {
			ingredients = {
				{type = "fluid", name = "kr-nitrogen", amount = 10},
				{type = "item", name = "kr-nitrogen", amount = 1},
				{type = "fluid", name = "kr-nitric-acid", amount = 10},
			},
			results = {
				{type = "fluid", name = "kr-nitrogen", amount = 5},
				{type = "fluid", name = "kr-nitric-acid", amount = 5},
			},
			main_product = "kr-nitric-acid",
		},
	},
	resource = {
		vent = {minable = {
			result = "kr-nitrogen",
			results = {{type = "fluid", name = "kr-nitric-acid", amount = 1}, {"kr-nitrogen", 1}},
		}},
	},
	tile = {
		lake = {fluid = "kr-nitrogen"},
		pool = {fluid = "kr-nitric-acid"},
	},
}})
compat.data_final_fixes()

local renamed = data.raw.recipe.mix
local ingredients = assert(renamed.ingredients)
local results = assert(renamed.results)
check(ingredients[1].name == "nitrogen", "nitrogen fluid ingredient is renamed")
check(ingredients[2].name == "kr-nitrogen", "an item with the same name stays unchanged")
check(ingredients[3].name == "nitric-acid", "nitric acid fluid ingredient is renamed")
check(results[1].name == "nitrogen" and results[2].name == "nitric-acid",
	"both fluid results are renamed")
check(renamed.main_product == "nitric-acid", "the fluid main product is renamed")
local resource = data.raw.resource.vent
local minable = assert(resource.minable)
check(minable.result == "nitrogen", "the mining result is renamed")
local minable_results = assert(minable.results)
local short_result = minable_results[2] --[[@as any]]
check(minable_results[1].name == "nitric-acid" and short_result[1] == "nitrogen",
	"named and short mining results are renamed")
local tiles = data.raw.tile
local lake = tiles.lake
local pool = tiles.pool
check(lake.fluid == "nitrogen" and pool.fluid == "nitric-acid",
	"both tile fluids are renamed")

-- There is no common nitrogen here, and the item results only share a name with a fluid.
rawset(_G, "data", {raw = {
	fluid = {
		["kr-nitrogen"] = {name = "kr-nitrogen"},
		["nitric-acid"] = {name = "nitric-acid"},
		["kr-nitric-acid"] = {name = "kr-nitric-acid"},
	},
	recipe = {
		mix = {
			ingredients = {{type = "fluid", name = "kr-nitrogen", amount = 10}},
			results = {
				{type = "fluid", name = "kr-nitrogen", amount = 5},
				{type = "item", name = "kr-nitric-acid", amount = 1},
				{name = "kr-nitric-acid", amount = 1},
			},
			main_product = "kr-nitrogen",
		},
	},
}})
compat.data_final_fixes()

local kept = data.raw.recipe.mix
local kept_ingredients = assert(kept.ingredients)
local kept_results = assert(kept.results)
check(kept_ingredients[1].name == "kr-nitrogen" and kept_results[1].name == "kr-nitrogen"
	and kept.main_product == "kr-nitrogen", "a fluid without a replacement stays unchanged")
check(kept_results[2].name == "kr-nitric-acid" and kept_results[3].name == "kr-nitric-acid",
	"item results with the name of a fluid stay unchanged")

print("test_k2so_tweaks: ok")
